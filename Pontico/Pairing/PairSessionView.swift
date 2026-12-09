import SwiftUI

/// Settings screen for starting or joining a Pair Mode session. Once `pairing` reaches
/// `.connected`, this view and Settings both dismiss so the user lands on the scoreboard.
struct PairSessionView: View {
    @ObservedObject var model: ScoreModel
    @ObservedObject var pairing: PairSessionManager
    @ObservedObject var pairAccess: PairAccessStore
    @Environment(\.dismiss) private var dismiss

    @State private var joinCodeInput = ""
    @State private var showJoinEntry = false
    @State private var showUnlock = false

    var body: some View {
        Group {
            switch pairing.status {
            case .idle:
                menu
            case .creatingSession, .joiningSession:
                ProgressView("Connecting…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .waitingForPartner(let code):
                waitingView(code: code)
            case .connected:
                connectedView
            }
        }
        .navigationTitle(showsPairChrome ? "Pair Mode" : "")
        .toolbar(showsPairChrome ? .visible : .hidden, for: .navigationBar)
        .toolbar {
            if showsPairChrome {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onChange(of: pairing.isConnected) { _, connected in
            if connected { dismiss() }
        }
        .alert("Pair Mode", isPresented: errorBinding) {
            Button("OK") { pairing.errorMessage = nil }
        } message: {
            Text(pairing.errorMessage ?? "")
        }
        .fullScreenCover(isPresented: $showJoinEntry) {
            PairNumberPad(code: $joinCodeInput) {
                let code = joinCodeInput
                showJoinEntry = false
                joinCodeInput = ""
                pairing.join(codeInput: code)
            } onCancel: {
                showJoinEntry = false
                joinCodeInput = ""
            }
        }
        .fullScreenCover(isPresented: $showUnlock) {
            PairUnlockView(pairAccess: pairAccess) {
                showUnlock = false
            }
        }
        .onChange(of: pairAccess.isUnlocked) { _, unlocked in
            if unlocked { showUnlock = false }
        }
    }

    /// Hide the nav title + Done while hosting so they don't collide with the code.
    private var showsPairChrome: Bool {
        switch pairing.status {
        case .idle, .creatingSession, .joiningSession:
            return true
        case .waitingForPartner, .connected:
            return false
        }
    }

    private var menuFooter: String {
        let base = "Score \(model.profile.title) together on two watches. Each watch scores its own side; long-press to end for both."
        if pairAccess.isUnlocked {
            return base
        }
        switch pairAccess.remainingFreeMatches {
        case 0:
            return "Unlock Pair Mode to start more matches. Join stays free."
        case 1:
            return "1 free hosted match left. Join is always free."
        default:
            return "\(pairAccess.remainingFreeMatches) free hosted matches left. Join is always free."
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { pairing.errorMessage != nil }, set: { if !$0 { pairing.errorMessage = nil } })
    }

    private var menu: some View {
        List {
            Section {
                Button {
                    if pairAccess.canStartSession {
                        pairing.startHosting(profile: model.profile)
                    } else {
                        showUnlock = true
                    }
                } label: {
                    Label("Start Paired Session", systemImage: pairAccess.canStartSession ? "personalhotspot" : "lock.fill")
                }
                Button {
                    showJoinEntry = true
                } label: {
                    Label("Join a Paired Session", systemImage: "person.2.wave.2")
                }
            } footer: {
                Text(menuFooter)
            }
        }
    }

    private func waitingView(code: String) -> some View {
        VStack(spacing: 8) {
            Text("Share this code")
                .font(.caption2)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                ForEach(Array(code.enumerated()), id: \.offset) { _, character in
                    Text(String(character))
                        .font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
                }
            }

            Spacer(minLength: 4)

            ProgressView()
            Text("Waiting for partner")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Button("Cancel", role: .cancel) {
                pairing.cancel()
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var connectedView: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(.green)
            Text("Paired!")
                .font(.headline)
            Text("Playing \(pairing.sport.title)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

}

/// Full-face join pad. Fills below the clock to the bottom — top inset is kept so
/// the time never sits on the keys.
private struct PairNumberPad: View {
    @Binding var code: String
    let onComplete: () -> Void
    let onCancel: () -> Void

    private let gap: CGFloat = 3

    var body: some View {
        GeometryReader { geo in
            let clockClearance = max(geo.safeAreaInsets.top, 20)
            let topBand: CGFloat = 22
            let sidePad: CGFloat = 3
            let bottomPad: CGFloat = 3
            let keyWidth = (geo.size.width - sidePad * 2 - gap * 2) / 3
            let keyHeight = (geo.size.height - clockClearance - topBand - bottomPad - gap * 3) / 4

            VStack(spacing: 0) {
                enteredCode
                    .frame(height: topBand)

                VStack(spacing: gap) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: gap) {
                            ForEach(1...3, id: \.self) { col in
                                key("\(row * 3 + col)", width: keyWidth, height: keyHeight)
                            }
                        }
                    }
                    HStack(spacing: gap) {
                        padButton(width: keyWidth, height: keyHeight) {
                            Image(systemName: "xmark")
                        } action: {
                            onCancel()
                        }
                        .accessibilityLabel("Cancel")

                        key("0", width: keyWidth, height: keyHeight)

                        padButton(width: keyWidth, height: keyHeight) {
                            Image(systemName: "delete.left")
                        } action: {
                            if !code.isEmpty { code.removeLast() }
                        }
                        .opacity(code.isEmpty ? 0.35 : 1)
                    }
                }
            }
            .padding(.top, clockClearance)
            .padding(.horizontal, sidePad)
            .padding(.bottom, bottomPad)
        }
        .background(Color.black)
        .toolbar(.hidden, for: .navigationBar)
        .ignoresSafeArea()
    }

    private var enteredCode: some View {
        HStack(spacing: 10) {
            ForEach(0..<PairSessionCode.length, id: \.self) { index in
                let value = digit(at: index)
                Text(value.isEmpty ? "·" : value)
                    .font(.system(size: 22, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(value.isEmpty ? Color.white.opacity(0.28) : .white)
            }
        }
        .animation(.snappy(duration: 0.15), value: code)
    }

    private func digit(at index: Int) -> String {
        guard index < code.count else { return "" }
        let stringIndex = code.index(code.startIndex, offsetBy: index)
        return String(code[stringIndex])
    }

    private func key(_ digit: String, width: CGFloat, height: CGFloat) -> some View {
        padButton(width: width, height: height) {
            Text(digit)
                .monospacedDigit()
        } action: {
            guard code.count < PairSessionCode.length else { return }
            code.append(digit)
            if code.count == PairSessionCode.length {
                onComplete()
            }
        }
    }

    private func padButton<Label: View>(
        width: CGFloat,
        height: CGFloat,
        @ViewBuilder label: () -> Label,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            label()
                .font(.system(size: min(width, height) * 0.52, weight: .medium))
                .frame(width: width, height: height)
                .background {
                    RoundedRectangle(cornerRadius: min(width, height) * 0.28, style: .continuous)
                        .fill(Color(white: 0.18))
                }
        }
        .buttonStyle(.plain)
    }
}

/// Compact watch paywall for the one-time Pair Mode unlock.
private struct PairUnlockView: View {
    @ObservedObject var pairAccess: PairAccessStore
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Unlock Pair Mode")
                    .font(.headline)
                Text("Start unlimited paired matches from this watch. Join stays free.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button {
                    Task { await pairAccess.purchase() }
                } label: {
                    if pairAccess.isPurchasing {
                        ProgressView()
                    } else if let price = pairAccess.product?.displayPrice {
                        Text("Unlock — \(price)")
                    } else {
                        Text("Unlock")
                    }
                }
                .disabled(pairAccess.isPurchasing)

                Button("Restore Purchase") {
                    Task { await pairAccess.restore() }
                }
                .disabled(pairAccess.isPurchasing)

                if let message = pairAccess.purchaseError {
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Button("Not Now", role: .cancel, action: onClose)
            }
            .padding(.horizontal, 4)
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close", action: onClose)
            }
        }
        .onAppear {
            pairAccess.purchaseError = nil
            Task { await pairAccess.refresh() }
        }
    }
}

#Preview {
    NavigationStack {
        PairSessionView(model: ScoreModel(), pairing: PairSessionManager(), pairAccess: PairAccessStore())
    }
}
