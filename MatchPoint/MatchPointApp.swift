import SwiftUI
import WatchKit

@main
struct MatchPointApp: App {
    @StateObject private var scoreModel = ScoreModel()
    @StateObject private var doubleTapMotion = DoubleTapMotionService()

    var body: some Scene {
        WindowGroup {
            RootView(scoreModel: scoreModel, doubleTapMotion: doubleTapMotion)
                .environmentObject(doubleTapMotion)
        }
    }
}

private struct RootView: View {
    @ObservedObject var scoreModel: ScoreModel
    @ObservedObject var doubleTapMotion: DoubleTapMotionService

    @State private var showOnboarding = false
    @State private var showWorkoutTip = false

    var body: some View {
        NavigationStack {
            ScoreboardView(model: scoreModel)
        }
        .onAppear {
            syncDoubleTapMotion()
            wireDoubleTapScoring()
            if !scoreModel.hasSeenOnboarding {
                showOnboarding = true
            } else if !scoreModel.hasSeenWorkoutTip {
                showWorkoutTip = true
            }
        }
        .onChange(of: scoreModel.inputMethod) { _, _ in
            syncDoubleTapMotion()
        }
        .onChange(of: scoreModel.debugDoubleTapMonitoring) { _, _ in
            syncDoubleTapMotion()
        }
        .onChange(of: scoreModel.developerModeUnlocked) { _, _ in
            syncDoubleTapMotion()
        }
        .onChange(of: scoreModel.onboardingReplayRequested) { _, requested in
            if requested { showOnboarding = true }
        }
        .onChange(of: scoreModel.workoutTipReplayRequested) { _, requested in
            if requested { showWorkoutTip = true }
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView {
                scoreModel.completeOnboarding()
                scoreModel.onboardingReplayRequested = false
                showOnboarding = false
                if !scoreModel.hasSeenWorkoutTip {
                    showWorkoutTip = true
                }
            }
        }
        .fullScreenCover(isPresented: $showWorkoutTip) {
            WorkoutInterruptionTipView {
                scoreModel.completeWorkoutTip()
                scoreModel.workoutTipReplayRequested = false
                showWorkoutTip = false
            }
        }
    }

    private func wireDoubleTapScoring() {
        doubleTapMotion.onDoubleTap = { [scoreModel] in
            guard scoreModel.effectiveInputMethod.usesMotionDoubleTap else { return }
            if scoreModel.profile == .tennis, scoreModel.tennis.matchComplete { return }
            scoreModel.pointHome()
            WKInterfaceDevice.current().play(.success)
        }
    }

    private func syncDoubleTapMotion() {
        let needsMotion = scoreModel.effectiveInputMethod.usesMotionDoubleTap || scoreModel.effectiveDebugDoubleTapMonitoring
        let kind = scoreModel.effectiveInputMethod.motionDetectorKind ?? .heuristic
        doubleTapMotion.consoleLoggingEnabled = scoreModel.effectiveDebugDoubleTapMonitoring
        doubleTapMotion.setActive(needsMotion, detectorKind: kind)
    }
}
