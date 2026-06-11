import SwiftUI

@main
struct MatchPointApp: App {
    @StateObject private var scoreModel = ScoreModel()
    @StateObject private var workoutManager = WorkoutSessionManager()

    var body: some Scene {
        WindowGroup {
            RootView(scoreModel: scoreModel, workoutManager: workoutManager)
                .environmentObject(workoutManager)
        }
    }
}

private struct RootView: View {
    @ObservedObject var scoreModel: ScoreModel
    @ObservedObject var workoutManager: WorkoutSessionManager

    var body: some View {
        NavigationStack {
            ScoreboardView(model: scoreModel)
        }
        .onAppear {
            Task {
                guard scoreModel.keepWatchActiveWithWorkoutSession else { return }
                let ok = await workoutManager.sync(
                    enabled: true,
                    activityType: scoreModel.profile.hkWorkoutActivityType
                )
                if !ok {
                    await MainActor.run { scoreModel.setKeepWatchActiveWithWorkoutSession(false) }
                }
            }
        }
        .onChange(of: scoreModel.keepWatchActiveWithWorkoutSession) { _, enabled in
            Task {
                let ok = await workoutManager.sync(
                    enabled: enabled,
                    activityType: scoreModel.profile.hkWorkoutActivityType
                )
                if enabled, !ok {
                    await MainActor.run { scoreModel.setKeepWatchActiveWithWorkoutSession(false) }
                }
            }
        }
        .onChange(of: scoreModel.profile) { _, _ in
            guard scoreModel.keepWatchActiveWithWorkoutSession else { return }
            Task {
                _ = await workoutManager.sync(
                    enabled: true,
                    activityType: scoreModel.profile.hkWorkoutActivityType
                )
            }
        }
    }
}
