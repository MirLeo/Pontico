import SwiftUI
import WatchKit

/// Shared shape for game/set-style match states (Tennis, Padel, Pickleball) so the scoreboard can
/// render any of them with one generic view.
protocol MatchScoreState {
    var matchComplete: Bool { get }
    func primaryLabel(isHome: Bool) -> String
    func detailLine(isHome: Bool) -> String
}

extension TennisMatchState: MatchScoreState {}
extension PickleballMatchState: MatchScoreState {}

struct ScoreboardView: View {
    @ObservedObject var model: ScoreModel
    @ObservedObject var pairing: PairSessionManager
    @ObservedObject var pairAccess: PairAccessStore
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    @State private var showResetConfirmation = false

    private let swipeThreshold: CGFloat = 28

    var body: some View {
        GeometryReader { geo in
            let half = geo.size.height / 2
            let scoreSize = min(geo.size.width * 0.46, geo.size.height * 0.28, 96)
            let subSize = max(11, scoreSize * 0.22)

            ZStack {
                VStack(spacing: 0) {
                    switch displayProfile {
                    case .general:
                        generalHalf(score: generalHome, height: half, scoreSize: scoreSize, isHome: true)
                        generalHalf(score: generalAway, height: geo.size.height - half, scoreSize: scoreSize, isHome: false)
                    case .tennis:
                        matchHalf(state: tennisState, height: half, scoreSize: scoreSize, subSize: subSize, isHome: true)
                        matchHalf(state: tennisState, height: geo.size.height - half, scoreSize: scoreSize, subSize: subSize, isHome: false)
                    case .padel:
                        matchHalf(state: padelState, height: half, scoreSize: scoreSize, subSize: subSize, isHome: true)
                        matchHalf(state: padelState, height: geo.size.height - half, scoreSize: scoreSize, subSize: subSize, isHome: false)
                    case .pickleball:
                        matchHalf(state: pickleballState, height: half, scoreSize: scoreSize, subSize: subSize, isHome: true)
                        matchHalf(state: pickleballState, height: geo.size.height - half, scoreSize: scoreSize, subSize: subSize, isHome: false)
                    }
                }
                .opacity(isLuminanceReduced ? 0.92 : 1.0)

                Color.clear
                    .contentShape(Rectangle())
                    .highPriorityGesture(dragGesture)
                    .simultaneousGesture(longPressGesture)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .top) {
                if pairing.isConnected {
                    Text("Paired")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.38), in: Capsule())
                        .padding(.top, 4)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                NavigationLink {
                    ProfilePickerView(model: model, pairing: pairing, pairAccess: pairAccess)
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(.black.opacity(0.38), in: Circle())
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mode")
                .padding(.trailing, 16)
                .padding(.bottom, 14)
            }
        }
        .ignoresSafeArea()
        .toolbar(.hidden, for: .navigationBar)
        .alert(resetTitle, isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                if pairing.isConnected {
                    pairing.endPairedSession()
                } else {
                    model.reset()
                }
                playHaptic(.success)
            }
        } message: {
            Text(resetMessage)
        }
    }

    private var displayProfile: ScoreProfile {
        pairing.isConnected ? pairing.sport : model.profile
    }

    private var generalHome: Int { pairing.isConnected ? pairing.engine.generalHome : model.homeScore }
    private var generalAway: Int { pairing.isConnected ? pairing.engine.generalAway : model.awayScore }
    private var tennisState: TennisMatchState { pairing.isConnected ? pairing.engine.tennis : model.tennis }
    private var padelState: TennisMatchState { pairing.isConnected ? pairing.engine.padel : model.padel }
    private var pickleballState: PickleballMatchState { pairing.isConnected ? pairing.engine.pickleball : model.pickleball }

    private var resetTitle: String {
        if pairing.isConnected { return "End paired session?" }
        switch model.profile {
        case .general: return "Reset scores?"
        case .tennis, .padel, .pickleball: return "Reset match?"
        }
    }

    private var resetMessage: String {
        if pairing.isConnected {
            return "This clears the score and ends the session on both watches."
        }
        switch model.profile {
        case .general:
            return "This clears both sides and cannot be undone."
        case .tennis, .padel:
            return "This clears games, sets, and the current point score."
        case .pickleball:
            return "This clears games and the current point score."
        }
    }

    private func generalHalf(score: Int, height: CGFloat, scoreSize: CGFloat, isHome: Bool) -> some View {
        ZStack {
            isHome ? ScoreboardPalette.homeBackground : ScoreboardPalette.awayBackground
            Text("\(score)")
                .font(.system(size: scoreSize, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.45)
                .lineLimit(1)
                .accessibilityLabel("\(score) points")
        }
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
    }

    private func matchHalf<State: MatchScoreState>(state: State, height: CGFloat, scoreSize: CGFloat, subSize: CGFloat, isHome: Bool) -> some View {
        ZStack {
            isHome ? ScoreboardPalette.homeBackground : ScoreboardPalette.awayBackground
            VStack(spacing: 3) {
                Text(state.primaryLabel(isHome: isHome))
                    .font(.system(size: state.matchComplete ? scoreSize * 0.55 : scoreSize, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                Text(state.detailLine(isHome: isHome))
                    .font(.system(size: subSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .minimumScaleFactor(0.65)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    // Symmetric (not trailing-only) horizontal padding on the away caption narrows
                    // its box enough to clear the settings button pinned at the bottom-trailing
                    // corner, without shifting the text's visual center off from the score digit
                    // above it — trailing-only padding looked "misaligned" on wider screens (Ultra)
                    // once the caption fit on one line instead of wrapping.
                    .padding(.horizontal, isHome ? 0 : 48)
            }
            .padding(.horizontal, 4)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(accessibilityLabel(state: state, isHome: isHome))
        }
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
    }

    private func accessibilityLabel<State: MatchScoreState>(state: State, isHome: Bool) -> String {
        "\(state.primaryLabel(isHome: isHome)), \(state.detailLine(isHome: isHome))"
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 22)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dy) >= abs(dx) {
                    if dy < -swipeThreshold {
                        scoreUp()
                        return
                    }
                    if dy > swipeThreshold {
                        scoreDown()
                        return
                    }
                } else if dx < -swipeThreshold {
                    undoSwipe()
                }
            }
    }

    private func scoreUp() {
        #if PONTICO_DOUBLE_TAP
        if model.inputMethod.usesMotionDoubleTap { return }
        #endif
        if pairing.isConnected {
            guard !pairing.engine.matchComplete else { return }
            pairing.scoreOwnSide()
            playHaptic(.success)
            return
        }
        guard canScore else { return }
        model.pointHome()
        playHaptic(.success)
    }

    private func scoreDown() {
        if pairing.isConnected {
            // Each watch only scores its own side during a paired session — the partner's
            // side can only be scored from the partner's own watch.
            playHaptic(.failure)
            return
        }
        guard canScore else { return }
        model.pointAway()
        playHaptic(.stop)
    }

    private func undoSwipe() {
        if pairing.isConnected {
            pairing.undoLast()
            playHaptic(.click)
            return
        }
        if model.canUndo {
            model.undo()
            playHaptic(.click)
        } else {
            playHaptic(.failure)
        }
    }

    private var canScore: Bool {
        switch model.profile {
        case .general: return true
        case .tennis: return !model.tennis.matchComplete
        case .padel: return !model.padel.matchComplete
        case .pickleball: return !model.pickleball.matchComplete
        }
    }

    private var longPressGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.55)
            .onEnded { _ in
                playHaptic(.click)
                showResetConfirmation = true
            }
    }

    private func playHaptic(_ type: WKHapticType) {
        WKInterfaceDevice.current().play(type)
    }
}

private enum ScoreboardPalette {
    static let homeBackground = Color(red: 0.0, green: 0.35, blue: 0.95)
    static let awayBackground = Color(red: 0.95, green: 0.22, blue: 0.21)
}

#Preview {
    ScoreboardView(model: ScoreModel(), pairing: PairSessionManager(), pairAccess: PairAccessStore())
}
