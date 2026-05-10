import SwiftUI
import WatchKit

struct ScoreboardView: View {
    @ObservedObject var model: ScoreModel
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    @State private var showResetConfirmation = false

    private let swipeThreshold: CGFloat = 28

    var body: some View {
        GeometryReader { geo in
            let half = geo.size.height / 2
            let scoreSize = min(geo.size.width * 0.38, 84)

            ZStack {
                VStack(spacing: 0) {
                    teamHalf(
                        score: model.homeScore,
                        height: half,
                        scoreSize: scoreSize,
                        background: ScoreboardPalette.homeBackground
                    )
                    teamHalf(
                        score: model.awayScore,
                        height: geo.size.height - half,
                        scoreSize: scoreSize,
                        background: ScoreboardPalette.awayBackground
                    )
                }
                .opacity(isLuminanceReduced ? 0.92 : 1.0)

                Color.clear
                    .contentShape(Rectangle())
                    .highPriorityGesture(dragGesture)
                    .simultaneousGesture(longPressGesture)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .alert("Reset scores?", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                model.reset()
                playHaptic(.success)
            }
        } message: {
            Text("This clears both sides and cannot be undone.")
        }
    }

    private func teamHalf(score: Int, height: CGFloat, scoreSize: CGFloat, background: Color) -> some View {
        ZStack {
            background
            Text("\(score)")
                .font(.system(size: scoreSize, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.45)
                .lineLimit(1)
                .accessibilityLabel("\(score) points")
        }
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 22)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dy) >= abs(dx) {
                    if dy < -swipeThreshold {
                        model.pointHome()
                        playHaptic(.directionUp)
                        return
                    }
                    if dy > swipeThreshold {
                        model.pointAway()
                        playHaptic(.directionDown)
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
    ScoreboardView(model: ScoreModel())
}
