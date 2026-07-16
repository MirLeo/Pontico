import SwiftUI
import WatchKit

@main
struct MatchPointApp: App {
    @StateObject private var scoreModel = ScoreModel()
    @StateObject private var workoutManager = WorkoutSessionManager()
    @StateObject private var doubleTapMotion = DoubleTapMotionService()

    var body: some Scene {
        WindowGroup {
            RootView(
                scoreModel: scoreModel,
                workoutManager: workoutManager,
                 doubleTapMotion: doubleTapMotion
            )
            .environmentObject(workoutManager)
            .environmentObject(doubleTapMotion)
        }
    }
}

private struct RootView: View {
    @ObservedObject var scoreModel: ScoreModel
    @ObservedObject var workoutManager: WorkoutSessionManager
    @ObservedObject var doubleTapMotion: DoubleTapMotionService

    var body: some View {
        NavigationStack {
            ScoreboardView(model: scoreModel)
        }
        .onAppear {
            syncWorkoutSessionIfNeeded()
            syncDoubleTapMotion()
            wireDoubleTapScoring()
        }
        .onChange(of: scoreModel.keepWatchActiveWithWorkoutSession) { _, _ in
            syncWorkoutSessionIfNeeded()
        }
        .onChange(of: scoreModel.profile) { _, _ in
            syncWorkoutSessionIfNeeded()
        }
        .onChange(of: scoreModel.inputMethod) { _, _ in
            syncDoubleTapMotion()
        }
        .onChange(of: scoreModel.debugDoubleTapMonitoring) { _, _ in
            syncDoubleTapMotion()
        }
    }

    private func wireDoubleTapScoring() {
        doubleTapMotion.onDoubleTap = { [scoreModel] in
            guard scoreModel.inputMethod.usesMotionDoubleTap else { return }
            if scoreModel.profile == .tennis, scoreModel.tennis.matchComplete { return }
            scoreModel.pointHome()
            WKInterfaceDevice.current().play(.success)
        }
    }

    private func syncDoubleTapMotion() {
        let needsMotion = scoreModel.inputMethod.usesMotionDoubleTap || scoreModel.debugDoubleTapMonitoring
        let kind = scoreModel.inputMethod.motionDetectorKind ?? .heuristic
        doubleTapMotion.consoleLoggingEnabled = scoreModel.debugDoubleTapMonitoring
        doubleTapMotion.setActive(needsMotion, detectorKind: kind)
    }

    private func syncWorkoutSessionIfNeeded() {
        Task {
            guard scoreModel.keepWatchActiveWithWorkoutSession else {
                _ = await workoutManager.sync(enabled: false, activityType: scoreModel.profile.hkWorkoutActivityType)
                return
            }
            let ok = await workoutManager.sync(
                enabled: true,
                activityType: scoreModel.profile.hkWorkoutActivityType
            )
            if !ok {
                await MainActor.run { scoreModel.setKeepWatchActiveWithWorkoutSession(false) }
            }
        }
    }
}
