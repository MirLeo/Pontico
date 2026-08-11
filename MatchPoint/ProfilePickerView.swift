import SwiftUI

struct ProfilePickerView: View {
    @ObservedObject var model: ScoreModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                Picker("Score with", selection: Binding(
                    get: { model.inputMethod },
                    set: { model.setInputMethod($0) }
                )) {
                    ForEach(ScoreInputMethod.allCases) { method in
                        Text(method.title).tag(method)
                    }
                }
            } header: {
                Text("Input")
            } footer: {
                Text(inputMethodFooter)
            }

            Section {
                Toggle(
                    "Double-tap debug",
                    isOn: Binding(
                        get: { model.debugDoubleTapMonitoring },
                        set: { model.setDebugDoubleTapMonitoring($0) }
                    )
                )
            } footer: {
                Text("Shows live gate, acceleration, and tap events on the scoreboard (probability/hits in ML mode). Also logs to the Xcode console (filter: DoubleTap) while the watch is connected.")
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

            Section {
                Button("Replay Tutorial") {
                    model.requestOnboardingReplay()
                    dismiss()
                }
                Button("Reduce Interruptions") {
                    model.requestWorkoutTipReplay()
                    dismiss()
                }
            }
        }
        .navigationTitle("Mode")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var inputMethodFooter: String {
        switch model.inputMethod {
        case .swipe:
            return "Swipe up for home, down for away, left to undo."
        case .doubleHandTap:
            return "Double hand tap (heuristic) adds a home point. Swipe down for away, left to undo. Wrist must be roughly vertical (tap-ready pose)."
        case .doubleHandTapML:
            return "Double hand tap (ML) adds a home point via the Core ML detector. Swipe down for away, left to undo. Wrist must be roughly vertical (tap-ready pose)."
        }
    }

    private var generalHelp: String {
        switch model.inputMethod {
        case .swipe:
            return "Swipe up/down for points, left to undo, long-press to reset."
        case .doubleHandTap, .doubleHandTapML:
            return "Double hand tap for home, swipe down for away, left to undo, long-press to reset."
        }
    }

    private var tennisHelp: String {
        switch model.inputMethod {
        case .swipe:
            return "Same gestures: points within the current game, games and sets update automatically. Tiebreak at 6–6. Best of three sets. Long-press to reset the match."
        case .doubleHandTap, .doubleHandTapML:
            return "Double hand tap scores a point for home; swipe down for away. Games and sets update automatically. Tiebreak at 6–6. Long-press to reset the match."
        }
    }
}

#Preview {
    NavigationStack {
        ProfilePickerView(model: ScoreModel())
            .environmentObject(DoubleTapMotionService())
    }
}
