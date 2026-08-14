import SwiftUI

/// Short, swipeable feature tour shown on first launch (and replayable from Settings) — modeled
/// after Apple's own watch gesture intros: a hand icon animating the motion along a soft trajectory
/// guide, one short phrase per slide, paging by swipe.
enum OnboardingGesture {
    case swipeUp
    case swipeDown
    case swipeLeft
    case longPress
}

private struct OnboardingPage: Identifiable {
    let id = UUID()
    let gesture: OnboardingGesture
    let title: String
}

struct OnboardingView: View {
    var onFinish: () -> Void

    @State private var page = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(gesture: .swipeUp, title: "You Score"),
        OnboardingPage(gesture: .swipeDown, title: "Away Scores"),
        OnboardingPage(gesture: .swipeLeft, title: "Undo"),
        OnboardingPage(gesture: .longPress, title: "Reset"),
    ]

    var body: some View {
        TabView(selection: $page) {
            ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                OnboardingPageView(page: page, isLast: index == pages.count - 1, onFinish: onFinish)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .background(Color.black)
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage
    let isLast: Bool
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Spacer(minLength: 0)
            GestureDemoView(gesture: page.gesture)
                .frame(height: 74)
            Text(page.title)
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            if isLast {
                Button("Get Started", action: onFinish)
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.0, green: 0.35, blue: 0.95))
            }
        }
        .padding(.horizontal, 6)
        .padding(.bottom, isLast ? 4 : 12)
    }
}

private enum GesturePhase: CaseIterable, Equatable {
    case start
    case end
    case reset
}

private struct GestureDemoView: View {
    let gesture: OnboardingGesture

    var body: some View {
        ZStack {
            trajectoryLine
            handContent
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var handContent: some View {
        switch gesture {
        case .swipeUp, .swipeDown, .swipeLeft:
            PhaseAnimator(GesturePhase.allCases) { phase in
                Image(systemName: symbolName)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .offset(offset(for: phase))
                    .opacity(opacity(for: phase))
            } animation: { phase in
                switch phase {
                case .end: return .easeInOut(duration: 0.85)
                case .reset: return .easeIn(duration: 0.18)
                case .start: return .easeOut(duration: 0.22)
                }
            }
        case .longPress:
            HoldDemoView()
        }
    }

    @ViewBuilder
    private var trajectoryLine: some View {
        switch gesture {
        case .swipeUp:
            trajectoryCapsule(vertical: true, start: .bottom, end: .top)
        case .swipeDown:
            trajectoryCapsule(vertical: true, start: .top, end: .bottom)
        case .swipeLeft:
            trajectoryCapsule(vertical: false, start: .trailing, end: .leading)
        case .longPress:
            EmptyView()
        }
    }

    private func trajectoryCapsule(vertical: Bool, start: UnitPoint, end: UnitPoint) -> some View {
        Capsule()
            .fill(
                LinearGradient(
                    colors: [Color.white.opacity(0.04), Color.white.opacity(0.5)],
                    startPoint: start,
                    endPoint: end
                )
            )
            .frame(width: vertical ? 3 : 46, height: vertical ? 46 : 3)
    }

    private var symbolName: String {
        switch gesture {
        case .swipeUp: return "hand.point.up.fill"
        case .swipeDown: return "hand.point.down.fill"
        case .swipeLeft: return "hand.point.left.fill"
        case .longPress: return "hand.tap.fill"
        }
    }

    private func offset(for phase: GesturePhase) -> CGSize {
        let distance: CGFloat = 18
        switch gesture {
        case .swipeUp:
            switch phase {
            case .start, .reset: return CGSize(width: 0, height: distance)
            case .end: return CGSize(width: 0, height: -distance)
            }
        case .swipeDown:
            switch phase {
            case .start, .reset: return CGSize(width: 0, height: -distance)
            case .end: return CGSize(width: 0, height: distance)
            }
        case .swipeLeft:
            switch phase {
            case .start, .reset: return CGSize(width: distance, height: 0)
            case .end: return CGSize(width: -distance, height: 0)
            }
        case .longPress:
            return .zero
        }
    }

    private func opacity(for phase: GesturePhase) -> Double {
        switch phase {
        case .start, .reset: return 0
        case .end: return 1
        }
    }
}

private struct HoldDemoView: View {
    @State private var pressed = false

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.white.opacity(0.3), lineWidth: 3)
                .frame(width: 46, height: 46)
            Circle()
                .trim(from: 0, to: pressed ? 1 : 0)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 46, height: 46)
                .rotationEffect(.degrees(-90))
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
                .scaleEffect(pressed ? 0.85 : 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pressed = true
            }
        }
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
