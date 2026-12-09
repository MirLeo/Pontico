import CloudKit
import Foundation

/// One synced action in a paired session's event log.
struct PairEvent: Equatable {
    static let recordType = "PairEvent"

    private enum Field {
        static let sessionCode = "sessionCode"
        static let scorer = "scorer"
        static let kind = "kind"
    }

    let recordID: CKRecord.ID
    let sessionCode: String
    let scorer: PairRole
    let kind: PairEventKind
    let createdAt: Date

    private init(recordID: CKRecord.ID, sessionCode: String, scorer: PairRole, kind: PairEventKind, createdAt: Date) {
        self.recordID = recordID
        self.sessionCode = sessionCode
        self.scorer = scorer
        self.kind = kind
        self.createdAt = createdAt
    }

    /// Local-only event so the scoring watch can update before CloudKit returns.
    static func local(sessionCode: String, scorer: PairRole, kind: PairEventKind) -> PairEvent {
        PairEvent(
            recordID: CKRecord.ID(recordName: UUID().uuidString),
            sessionCode: sessionCode,
            scorer: scorer,
            kind: kind,
            createdAt: Date()
        )
    }

    init?(record: CKRecord) {
        guard
            let sessionCode = record[Field.sessionCode] as? String,
            let scorerRaw = record[Field.scorer] as? String,
            let scorer = PairRole(rawValue: scorerRaw),
            let kindRaw = record[Field.kind] as? String,
            let kind = PairEventKind(rawValue: kindRaw)
        else { return nil }

        self.recordID = record.recordID
        self.sessionCode = sessionCode
        self.scorer = scorer
        self.kind = kind
        self.createdAt = record.creationDate ?? Date()
    }

    /// Deterministic ID so both watches fetch by name — no query index required.
    static func recordID(sessionCode: String, index: Int) -> CKRecord.ID {
        CKRecord.ID(recordName: "\(sessionCode)-e\(index)")
    }

    static func newRecord(sessionCode: String, index: Int, scorer: PairRole, kind: PairEventKind) -> CKRecord {
        let record = CKRecord(recordType: recordType, recordID: recordID(sessionCode: sessionCode, index: index))
        record[Field.sessionCode] = sessionCode
        record[Field.scorer] = scorer.rawValue
        record[Field.kind] = kind.rawValue
        return record
    }
}
