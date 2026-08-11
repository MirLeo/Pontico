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
    @EnvironmentObject private var doubleTapMotion: DoubleTapMotionService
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
                    switch model.profile {
                    case .general:
                        generalHalf(score: model.homeScore, height: half, scoreSize: scoreSize, isHome: true)
                        generalHalf(score: model.awayScore, height: geo.size.height - half, scoreSize: scoreSize, isHome: false)
                    case .tennis:
                        matchHalf(state: model.tennis, height: half, scoreSize: scoreSize, subSize: subSize, isHome: true)
                        matchHalf(state: model.tennis, height: geo.size.height - half, scoreSize: scoreSize, subSize: subSize, isHome: false)
                    case .padel:
                        matchHalf(state: model.padel, height: half, scoreSize: scoreSize, subSize: subSize, isHome: true)
                        matchHalf(state: model.padel, height: geo.size.height - half, scoreSize: scoreSize, subSize: subSize, isHome: false)
                    case .pickleball:
                        matchHalf(state: model.pickleball, height: half, scoreSize: scoreSize, subSize: subSize, isHome: true)
                        matchHalf(state: model.pickleball, height: geo.size.height - half, scoreSize: scoreSize, subSize: subSize, isHome: false)
                    }
                }
                .opacity(isLuminanceReduced ? 0.92 : 1.0)

                Color.clear
                    .contentShape(Rectangle())
                    .highPriorityGesture(dragGesture)
                    .simultaneousGesture(longPressGesture)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .topLeading) {
                if model.effectiveDebugDoubleTapMonitoring {
                    DoubleTapDebugOverlay(snapshot: doubleTapMotion.debugSnapshot)
                        .padding(.leading, 6)
                        .padding(.top, 6)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                NavigationLink {
                    ProfilePickerView(model: model)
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
                .padding(.trailing, 8)
                .padding(.bottom, 8)
            }
        }
        .ignoresSafeArea()
        .toolbar(.hidden, for: .navigationBar)
        .alert(resetTitle, isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                model.reset()
                playHaptic(.success)
            }
        } message: {
            Text(resetMessage)
        }
    }

    private var resetTitle: String {
        switch model.profile {
        case .general: return "Reset scores?"
        case .tennis, .padel, .pickleball: return "Reset match?"
        }
    }

    private var resetMessage: String {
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
                    .padding(.horizontal, isHome ? 0 : 40)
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
                        guard !model.effectiveInputMethod.usesMotionDoubleTap else { return }
                        if !canScore { return }
                        model.pointHome()
                        playHaptic(.success)
                        return
                    }
                    if dy > swipeThreshold {
                        if !canScore { return }
                        model.pointAway()
                        playHaptic(.stop)
                        return
                    }
                } else if dx < -swipeThreshold {
                    if model.canUndo {
                        model.undo()
                        playHaptic(.click)
                    } else {
                        playHaptic(.failure)
                    }
                }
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

extension TennisMatchState {
    func detailLine(isHome: Bool) -> String {
        if matchComplete {
            return "Final \(homeSets)–\(awaySets) sets"
        }
        if inTiebreak {
            return "Tiebreak · \(homeSets)–\(awaySets) sets"
        }
        let g = isHome ? homeGames : awayGames
        return "\(g) games · \(homeSets)–\(awaySets) sets"
    }
}

#Preview {
    ScoreboardView(model: ScoreModel())
        .environmentObject(DoubleTapMotionService())
}
