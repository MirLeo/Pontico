import SwiftUI

@main
struct MatchPointApp: App {
    @StateObject private var scoreModel = ScoreModel()

    var body: some Scene {
        WindowGroup {
            RootView(scoreModel: scoreModel)
        }
    }
}

private struct RootView: View {
    @ObservedObject var scoreModel: ScoreModel

    @State private var showOnboarding = false
    @State private var showWorkoutTip = false

    var body: some View {
        NavigationStack {
            ScoreboardView(model: scoreModel)
        }
        .onAppear {
            if !scoreModel.hasSeenOnboarding {
                showOnboarding = true
            } else if !scoreModel.hasSeenWorkoutTip {
                showWorkoutTip = true
            }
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
}
