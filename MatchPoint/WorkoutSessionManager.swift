import Combine
import Foundation
import HealthKit

extension ScoreProfile {
    var hkWorkoutActivityType: HKWorkoutActivityType {
        switch self {
        case .general: return .other
        case .tennis: return .tennis
        }
    }
}

/// Active `HKWorkoutSession` so watchOS treats MatchPoint like other workout apps (less aggressive suspension when the display sleeps).
/// This does **not** control which screen appears when you raise your wrist—that is a system/watch-face setting.
final class WorkoutSessionManager: NSObject, ObservableObject {
    private let healthStore = HKHealthStore()
    private var workoutSession: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    @Published private(set) var isRunning = false
    @Published var lastErrorMessage: String?

    private let stateLock = NSLock()

    func sync(enabled: Bool, activityType: HKWorkoutActivityType) async -> Bool {
        await MainActor.run { self.lastErrorMessage = nil }

        if !enabled {
            await endWorkout()
            return true
        }

        guard HKHealthStore.isHealthDataAvailable() else {
            await MainActor.run { self.lastErrorMessage = "Health isn’t available here (try a real Apple Watch)." }
            return false
        }

        await endWorkout()
        return await startWorkout(activityType: activityType)
    }

    private func startWorkout(activityType: HKWorkoutActivityType) async -> Bool {
        let authorized = await requestAuthorization()
        guard authorized else {
            await MainActor.run { self.lastErrorMessage = "Allow Health access to use this option." }
            return false
        }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activityType
        configuration.locationType = .unknown

        do {
            let session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            let workoutBuilder = session.associatedWorkoutBuilder()
            workoutBuilder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: configuration)
            session.delegate = self
            workoutBuilder.delegate = self

            stateLock.lock()
            workoutSession = session
            builder = workoutBuilder
            stateLock.unlock()

            let startDate = Date()
            session.startActivity(with: startDate)

            let beganOK: Bool = await withCheckedContinuation { continuation in
                workoutBuilder.beginCollection(withStart: startDate) { success, _ in
                    continuation.resume(returning: success)
                }
            }

            guard beganOK else {
                await MainActor.run { self.lastErrorMessage = "Couldn’t start workout session." }
                session.end()
                tearDownSession()
                return false
            }

            await MainActor.run { self.isRunning = true }
            return true
        } catch {
            await MainActor.run { self.lastErrorMessage = error.localizedDescription }
            tearDownSession()
            return false
        }
    }

    private func endWorkout() async {
        stateLock.lock()
        let session = workoutSession
        let workoutBuilder = builder
        stateLock.unlock()

        guard let session, let workoutBuilder else {
            tearDownSession()
            return
        }

        let endDate = Date()
        if session.state != .ended {
            session.end()
        }

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            workoutBuilder.endCollection(withEnd: endDate) { _, _ in
                workoutBuilder.finishWorkout { _, _ in
                    continuation.resume()
                }
            }
        }

        tearDownSession()
        await MainActor.run { self.isRunning = false }
    }

    private func tearDownSession() {
        stateLock.lock()
        workoutSession = nil
        builder = nil
        stateLock.unlock()
    }

    private func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            let share: Set<HKSampleType> = [HKObjectType.workoutType()]
            let read: Set<HKObjectType> = [HKObjectType.workoutType()]
            healthStore.requestAuthorization(toShare: share, read: read) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}

extension WorkoutSessionManager: HKWorkoutSessionDelegate {
    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {
        if toState == .ended {
            Task { @MainActor in self.isRunning = false }
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            self.lastErrorMessage = error.localizedDescription
            self.isRunning = false
        }
    }
}

extension WorkoutSessionManager: HKLiveWorkoutBuilderDelegate {
    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {}

    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
