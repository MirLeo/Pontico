import SwiftUI

struct ProfilePickerView: View {
    @ObservedObject var model: ScoreModel
    @ObservedObject var pairing: PairSessionManager
    @ObservedObject var pairAccess: PairAccessStore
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

            if DoubleTapExperiment.isEnabled {
                Section {
                    Picker(
                        "Scoring",
                        selection: Binding(
                            get: { model.inputMethod },
                            set: { model.setInputMethod($0) }
                        )
                    ) {
                        ForEach(ScoreInputMethod.allCases) { method in
                            Text(method.title).tag(method)
                        }
                    }
                } footer: {
                    Text("Experimental. A double tap on your watch scores your side. Swipe up is turned off; swipe down, undo, and reset still work.")
                }
            }

            Section {
                NavigationLink {
                    PairSessionView(model: model, pairing: pairing, pairAccess: pairAccess)
                } label: {
                    Label(pairing.isConnected ? "Pair Mode · Connected" : "Pair Mode", systemImage: "personalhotspot")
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
                Text("Pontico")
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
        .onChange(of: pairing.isConnected) { _, connected in
            if connected { dismiss() }
        }
    }
}

#Preview {
    NavigationStack {
        ProfilePickerView(model: ScoreModel(), pairing: PairSessionManager(), pairAccess: PairAccessStore())
    }
}
