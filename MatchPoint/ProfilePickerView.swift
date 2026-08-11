import SwiftUI

struct ProfilePickerView: View {
    @ObservedObject var model: ScoreModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                ForEach(ScoreProfile.allCases) { sport in
                    Button {
                        model.setProfile(sport)
                    } label: {
                        HStack {
                            Label(sport.title, systemImage: sport.symbolName)
                            Spacer()
                            if model.profile == sport {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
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

            Section {
                Text("CourtSwipe")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Settings")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProfilePickerView(model: ScoreModel())
    }
}
