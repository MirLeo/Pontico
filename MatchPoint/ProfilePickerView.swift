import SwiftUI

struct ProfilePickerView: View {
    @ObservedObject var model: ScoreModel
    @EnvironmentObject private var workoutManager: WorkoutSessionManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                Toggle(
                    "Keep watch active",
                    isOn: Binding(
                        get: { model.keepWatchActiveWithWorkoutSession },
                        set: { model.setKeepWatchActiveWithWorkoutSession($0) }
                    )
                )
            } header: {
                Text("During play")
            } footer: {
                Text(keepActiveFooter)
            }

            Section {
                ForEach(ScoreProfile.allCases) { mode in
                    Button {
                        model.setProfile(mode)
                    } label: {
                        HStack {
                            Text(mode.title)
                            Spacer()
                            if model.profile == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
            } header: {
                Text("Score mode")
            }

            Section {
                Text(generalHelp)
            } header: {
                Text("General")
            }

            Section {
                Text(tennisHelp)
            } header: {
                Text("Tennis")
            }
        }
        .navigationTitle("Mode")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
        .alert(
            "Workout session",
            isPresented: Binding(
                get: { workoutManager.lastErrorMessage != nil },
                set: { if !$0 { workoutManager.lastErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                workoutManager.lastErrorMessage = nil
            }
        } message: {
            Text(workoutManager.lastErrorMessage ?? "")
        }
    }

    private var keepActiveFooter: String {
        "Starts a HealthKit workout (Tennis or Other) for workout-style behavior when the display sleeps. It does not choose which app appears when you raise your wrist—use Watch Settings → General → Return to Clock for that."
    }

    private var generalHelp: String {
        "Swipe up/down for points, left to undo, long-press to reset."
    }

    private var tennisHelp: String {
        "Same gestures: points within the current game, games and sets update automatically. Tiebreak at 6–6. Best of three sets. Long-press to reset the match."
    }
}

#Preview {
    NavigationStack {
        ProfilePickerView(model: ScoreModel())
            .environmentObject(WorkoutSessionManager())
    }
}
