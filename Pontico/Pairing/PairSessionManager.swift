import CloudKit
import Foundation
import WatchKit

/// Owns the CloudKit side of Pair Mode: creating/joining a session, polling for the partner's
/// events, and exposing the derived `PairMatchEngine` state for the scoreboard to render.
///
/// Uses the CloudKit **public** database. Events are stored as `CODE-e1`, `CODE-e2`, … and the
/// session record's `status` field holds `active:N` / `ended`. That avoids `CKQuery` (which
/// silently fails in Production if `sessionCode` / `creationDate` indexes were never deployed).
@MainActor
final class PairSessionManager: ObservableObject {
    enum Status: Equatable {
        case idle
        case creatingSession
        case waitingForPartner(code: String)
        case joiningSession
        case connected(code: String)
    }

    private enum SessionField {
        static let sport = "sport"
        static let status = "status"
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var role: PairRole?
    @Published private(set) var sport: ScoreProfile = .general
    @Published private(set) var engine = PairMatchEngine(profile: .general)
    @Published var errorMessage: String?

    var onSessionEnded: (() -> Void)?
    /// Fired once per hosted session when the other watch joins — not when the code is created.
    var onHostedMatchBecameActive: (() -> Void)?

    var isConnected: Bool {
        if case .connected = status { return true }
        return false
    }

    private let container = CKContainer(identifier: "iCloud.com.mirleo.Pontico")
    private lazy var database = container.publicCloudDatabase

    private var sessionCode: String?
    private var pollTask: Task<Void, Never>?
    private var cachedEvents: [PairEvent] = []
    /// Events this watch has applied locally but not yet confirmed in CloudKit.
    private var pendingEvents: [PairEvent] = []
    private var isUploading = false
    private var isFinishing = false
    private var didCountHostedMatch = false

    // MARK: - Hosting

    func startHosting(profile: ScoreProfile) {
        errorMessage = nil
        status = .creatingSession
        pollTask?.cancel()

        pollTask = Task {
            do {
                try await confirmICloudAvailable()
                let code = try await createUniqueSession(profile: profile)
                guard !Task.isCancelled else { return }
                sessionCode = code
                role = .host
                sport = profile
                cachedEvents = []
                engine = PairMatchEngine(profile: profile)
                status = .waitingForPartner(code: code)
                await pollLoop()
            } catch {
                fail(with: error)
            }
        }
    }

    // MARK: - Joining

    func join(codeInput: String) {
        let code = PairSessionCode.normalize(codeInput)
        guard code.count == PairSessionCode.length else {
            errorMessage = "Enter the \(PairSessionCode.length)-digit code shown on the host's watch."
            return
        }

        errorMessage = nil
        status = .joiningSession
        pollTask?.cancel()

        pollTask = Task {
            do {
                try await confirmICloudAvailable()
                let profile = try await joinSession(code: code)
                guard !Task.isCancelled else { return }
                sessionCode = code
                role = .joiner
                sport = profile
                cachedEvents = []
                engine = PairMatchEngine(profile: profile)
                status = .connected(code: code)
                await pollLoop()
            } catch {
                fail(with: error)
            }
        }
    }

    // MARK: - Scoring

    func scoreOwnSide() {
        addEvent(kind: .point)
    }

    func undoLast() {
        addEvent(kind: .undo)
    }

    /// Ends the session for both watches — mirrors the normal "long-press to reset" gesture.
    func endPairedSession() {
        guard let code = sessionCode else {
            teardown()
            return
        }
        let eventCount = cachedEvents.count
        leaveSessionLocally()
        Task {
            await markSessionEnded(code: code)
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            await deleteSession(code: code, eventCount: eventCount)
        }
    }

    /// Leaves before a match starts: a host nobody has joined yet, or a joiner backing out.
    func cancel() {
        let codeToClean = sessionCode
        let wasHost = role == .host
        leaveSessionLocally()
        if wasHost, let code = codeToClean {
            Task { await self.deleteSession(code: code, eventCount: 0) }
        }
    }

    // MARK: - Internals

    private func addEvent(kind: PairEventKind) {
        guard let code = sessionCode, let role else { return }
        pendingEvents.append(.local(sessionCode: code, scorer: role, kind: kind))
        publishEngine()
        Task { await uploadPendingEvents(code: code) }
    }

    private func publishEngine() {
        guard let role else { return }
        engine = PairMatchEngine.replay(profile: sport, events: cachedEvents + pendingEvents, myRole: role)
    }

    /// Partner points show as Away on this watch — same haptic as swipe-down in solo.
    private func playFeedback(forIncoming events: [PairEvent], myRole: PairRole) {
        let partnerScored = events.contains { $0.kind == .point && $0.scorer != myRole }
        let partnerUndid = events.contains { $0.kind == .undo && $0.scorer != myRole }
        guard partnerScored || partnerUndid else { return }
        WKInterfaceDevice.current().play(partnerScored ? .stop : .click)
    }

    private func uploadPendingEvents(code: String) async {
        guard !isUploading else { return }
        isUploading = true
        defer { isUploading = false }

        while let pending = pendingEvents.first {
            do {
                let index = try await reserveNextEventIndex(code: code)
                let record = PairEvent.newRecord(
                    sessionCode: code,
                    index: index,
                    scorer: pending.scorer,
                    kind: pending.kind
                )
                _ = try await database.save(record)
                if pendingEvents.first == pending {
                    pendingEvents.removeFirst()
                }
                if let event = PairEvent(record: record), cachedEvents.count == index - 1 {
                    cachedEvents.append(event)
                    publishEngine()
                } else {
                    await refreshEvents(code: code)
                }
            } catch {
                return
            }
        }
    }

    private func pollLoop() async {
        while !Task.isCancelled {
            switch status {
            case .waitingForPartner(let code):
                await checkForPartner(code: code)
            case .connected(let code):
                if await sessionIsEnded(code: code) {
                    leaveSessionLocally()
                    return
                }
                await refreshEvents(code: code)
            default:
                return
            }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
        }
    }

    private func checkForPartner(code: String) async {
        do {
            let record = try await database.record(for: CKRecord.ID(recordName: code))
            if SessionPhase(raw: record[SessionField.status] as? String).isActive {
                status = .connected(code: code)
                countHostedMatchIfNeeded()
            } else if SessionPhase(raw: record[SessionField.status] as? String) == .ended {
                leaveSessionLocally()
            }
        } catch {
            // Keep waiting silently; a single failed poll shouldn't cancel the session.
        }
    }

    private func sessionIsEnded(code: String) async -> Bool {
        do {
            let record = try await database.record(for: CKRecord.ID(recordName: code))
            return SessionPhase(raw: record[SessionField.status] as? String) == .ended
        } catch let error as CKError where error.code == .unknownItem {
            return true
        } catch {
            return false
        }
    }

    private func refreshEvents(code: String) async {
        guard let role else { return }
        do {
            let record = try await database.record(for: CKRecord.ID(recordName: code))
            let phase = SessionPhase(raw: record[SessionField.status] as? String)
            let count = phase.eventCount
            guard count > 0 else {
                cachedEvents = []
                publishEngine()
                return
            }

            if cachedEvents.count > count {
                cachedEvents = Array(cachedEvents.prefix(count))
            }

            var incoming: [PairEvent] = []
            if cachedEvents.count < count {
                for index in (cachedEvents.count + 1)...count {
                    let eventRecord = try await database.record(for: PairEvent.recordID(sessionCode: code, index: index))
                    if let event = PairEvent(record: eventRecord) {
                        cachedEvents.append(event)
                        incoming.append(event)
                    }
                }
            }

            publishEngine()
            playFeedback(forIncoming: incoming, myRole: role)
        } catch {
            // Leave the last known engine state in place and try again on the next tick.
        }
    }

    /// Atomically reserves the next `CODE-eN` slot by updating `status` to `active:N`.
    private func reserveNextEventIndex(code: String) async throws -> Int {
        for _ in 0..<8 {
            let record = try await database.record(for: CKRecord.ID(recordName: code))
            let phase = SessionPhase(raw: record[SessionField.status] as? String)
            guard phase.isActive else { throw PairSessionError.sessionNotFound }
            let next = phase.eventCount + 1
            record[SessionField.status] = SessionPhase.active(eventCount: next).rawValue
            do {
                _ = try await database.save(record)
                return next
            } catch let error as CKError where error.code == .serverRecordChanged {
                continue
            }
        }
        throw PairSessionError.couldNotAllocateCode
    }

    private func markSessionEnded(code: String) async {
        do {
            let record = try await database.record(for: CKRecord.ID(recordName: code))
            record[SessionField.status] = SessionPhase.ended.rawValue
            _ = try await database.save(record)
        } catch {
            // Local teardown still happens so this watch leaves the session.
        }
    }

    /// Drops Pair Mode and returns to the solo scoreboard without killing the app.
    private func leaveSessionLocally() {
        guard !isFinishing else { return }
        isFinishing = true
        onSessionEnded?()
        teardown()
    }

    private func createUniqueSession(profile: ScoreProfile) async throws -> String {
        for _ in 0..<5 {
            let code = PairSessionCode.generate()
            do {
                _ = try await database.record(for: CKRecord.ID(recordName: code))
                continue
            } catch let error as CKError where error.code == .unknownItem {
                let record = CKRecord(recordType: "PairSession", recordID: CKRecord.ID(recordName: code))
                record[SessionField.sport] = profile.rawValue
                record[SessionField.status] = SessionPhase.waiting.rawValue
                _ = try await database.save(record)
                return code
            }
        }
        throw PairSessionError.couldNotAllocateCode
    }

    private func joinSession(code: String) async throws -> ScoreProfile {
        let record: CKRecord
        do {
            record = try await database.record(for: CKRecord.ID(recordName: code))
        } catch let error as CKError where error.code == .unknownItem {
            throw PairSessionError.sessionNotFound
        }

        guard
            let sportRaw = record[SessionField.sport] as? String,
            let profile = ScoreProfile(rawValue: sportRaw)
        else {
            throw PairSessionError.sessionNotFound
        }

        let phase = SessionPhase(raw: record[SessionField.status] as? String)
        guard phase == .waiting || phase.isActive else {
            throw PairSessionError.sessionNotFound
        }

        record[SessionField.status] = SessionPhase.active(eventCount: phase.eventCount).rawValue
        _ = try await database.save(record)
        return profile
    }

    private func deleteSession(code: String, eventCount: Int) async {
        _ = try? await database.deleteRecord(withID: CKRecord.ID(recordName: code))
        guard eventCount > 0 else { return }
        for index in 1...eventCount {
            _ = try? await database.deleteRecord(withID: PairEvent.recordID(sessionCode: code, index: index))
        }
    }

    private func confirmICloudAvailable() async throws {
        let accountStatus = try await container.accountStatus()
        guard accountStatus == .available else {
            throw PairSessionError.iCloudUnavailable
        }
    }

    private func fail(with error: Error) {
        errorMessage = (error as? PairSessionError)?.message
            ?? "Couldn't connect. Check your connection and try again."
        teardown()
    }

    private func teardown() {
        pollTask?.cancel()
        pollTask = nil
        status = .idle
        role = nil
        sessionCode = nil
        cachedEvents = []
        pendingEvents = []
        isUploading = false
        isFinishing = false
        didCountHostedMatch = false
        engine = PairMatchEngine(profile: .general)
    }

    private func countHostedMatchIfNeeded() {
        guard role == .host, !didCountHostedMatch else { return }
        didCountHostedMatch = true
        onHostedMatchBecameActive?()
    }
}

/// Encoded in PairSession.status. `active:12` means events `CODE-e1`…`CODE-e12` exist.
private enum SessionPhase: Equatable {
    case waiting
    case active(eventCount: Int)
    case ended

    init(raw: String?) {
        guard let raw else {
            self = .waiting
            return
        }
        if raw == "waiting" {
            self = .waiting
        } else if raw == "ended" {
            self = .ended
        } else if raw == "active" {
            self = .active(eventCount: 0)
        } else if raw.hasPrefix("active:"), let count = Int(raw.dropFirst("active:".count)) {
            self = .active(eventCount: max(0, count))
        } else {
            self = .waiting
        }
    }

    var rawValue: String {
        switch self {
        case .waiting: return "waiting"
        case .ended: return "ended"
        case .active(let count): return count == 0 ? "active" : "active:\(count)"
        }
    }

    var isActive: Bool {
        if case .active = self { return true }
        return false
    }

    var eventCount: Int {
        if case .active(let count) = self { return count }
        return 0
    }
}

private enum PairSessionError: Error {
    case iCloudUnavailable
    case sessionNotFound
    case couldNotAllocateCode

    var message: String {
        switch self {
        case .iCloudUnavailable: return "Sign in to iCloud on this Apple Watch to use Pair Mode."
        case .sessionNotFound: return "Session not found. Check the code and try again."
        case .couldNotAllocateCode: return "Couldn't start a session. Try again."
        }
    }
}
