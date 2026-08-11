import SwiftUI

struct ProfilePickerView: View {
    @ObservedObject var model: ScoreModel
    @Environment(\.dismiss) private var dismiss

    @State private var hiddenUnlockTaps = 0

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

            if model.developerModeUnlocked {
                Section {
                    Picker("Score with", selection: Binding(
                        get: { model.inputMethod },
                        set: { model.setInputMethod($0) }
                    )) {
                        ForEach(ScoreInputMethod.allCases) { method in
                            Text(method.title).tag(method)
                        }
                    }
                    Toggle(
                        "Double-tap debug",
                        isOn: Binding(
                            get: { model.debugDoubleTapMonitoring },
                            set: { model.setDebugDoubleTapMonitoring($0) }
                        )
                    )
                } header: {
                    Text("Developer")
                }
            }

            Section {
                Text("MatchPoint")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: registerHiddenUnlockTap)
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

    private func registerHiddenUnlockTap() {
        hiddenUnlockTaps += 1
        if hiddenUnlockTaps >= 5 {
            hiddenUnlockTaps = 0
            model.setDeveloperModeUnlocked(!model.developerModeUnlocked)
        }
    }
}

#Preview {
    NavigationStack {
        ProfilePickerView(model: ScoreModel())
    }
}
