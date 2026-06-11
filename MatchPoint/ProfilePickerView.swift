import SwiftUI

struct ProfilePickerView: View {
    @ObservedObject var model: ScoreModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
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
    }
}
