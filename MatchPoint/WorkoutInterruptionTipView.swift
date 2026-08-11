import SwiftUI

/// Walks through disabling watchOS's "Return to App" for Workout (Settings → General → Return to
/// Clock → Workout), so an active workout session stops stealing the screen back from CourtSwipe on
/// wrist-raise. This is a system setting we can't toggle programmatically — screens are recreated as
/// lightweight vector mockups (rather than embedding photo screenshots) so text stays crisp at watch size.
struct WorkoutInterruptionTipView: View {
    var onFinish: () -> Void

    @State private var page = 0

    private let pageCount = 4

    var body: some View {
        TabView(selection: $page) {
            SettingsStepView(overline: "Settings") {
                RowMock(icon: "switch.2", tint: .gray, title: "Control Center", highlighted: false)
                RowMock(icon: "gearshape.fill", tint: .gray, title: "General", highlighted: true)
            } caption: {
                "Open Settings, then General"
            }
            .tag(0)

            SettingsStepView(overline: "General") {
                RowMock(icon: nil, tint: .clear, title: "Background App Refresh", highlighted: false)
                RowMock(icon: nil, tint: .clear, title: "Return to Clock", highlighted: true)
            } caption: {
                "Tap Return to Clock"
            }
            .tag(1)

            SettingsStepView(overline: "Return to Clock") {
                RowMock(icon: "cloud.fill", tint: .blue, title: "Weather", highlighted: false)
                RowMock(icon: "figure.run", tint: .green, title: "Workout", highlighted: true)
            } caption: {
                "Tap Workout"
            }
            .tag(2)

            WorkoutToggleStepView(onFinish: onFinish)
                .tag(3)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .background(Color.black)
    }
}

private struct SettingsStepView<Rows: View>: View {
    let overline: String
    @ViewBuilder var rows: Rows
    let caption: () -> String

    var body: some View {
        ScrollView {
            VStack(spacing: 5) {
                NavHeader(title: overline)
                VStack(spacing: 4) {
                    rows
                }
                Text(caption())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 6)
            .padding(.top, 2)
            .padding(.bottom, 6)
        }
        .scrollIndicators(.hidden)
    }
}

private struct WorkoutToggleStepView: View {
    var onFinish: () -> Void

    @State private var toggleOn = true

    var body: some View {
        ScrollView {
            VStack(spacing: 5) {
                NavHeader(title: "Workout")
                Text("WHEN IN SESSION")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack {
                    Text("Return to App")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer()
                    ToggleMock(isOn: toggleOn)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

                Text("Turn this off so CourtSwipe stays on screen")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 2)
                Button("Got it", action: onFinish)
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.0, green: 0.35, blue: 0.95))
            }
            .padding(.horizontal, 6)
            .padding(.top, 2)
            .padding(.bottom, 6)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).delay(0.5).repeatForever(autoreverses: true)) {
                toggleOn = false
            }
        }
    }
}

private struct NavHeader: View {
    let title: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "chevron.left")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.4))
                .padding(4)
                .background(Color.white.opacity(0.12), in: Circle())
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.35, green: 0.65, blue: 1.0))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
    }
}

private struct RowMock: View {
    let icon: String?
    let tint: Color
    let title: String
    let highlighted: Bool

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 19, height: 19)
                    .background(tint, in: Circle())
            }
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            if highlighted {
                TapPulse()
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(highlighted ? 0.16 : 0.08), in: RoundedRectangle(cornerRadius: 11))
        .overlay(
            RoundedRectangle(cornerRadius: 11)
                .strokeBorder(highlighted ? Color(red: 0.35, green: 0.65, blue: 1.0) : .clear, lineWidth: 1.5)
        )
    }
}

private struct TapPulse: View {
    @State private var pulse = false

    var body: some View {
        Image(systemName: "hand.tap.fill")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .padding(4)
            .background(Color(red: 0.0, green: 0.35, blue: 0.95), in: Circle())
            .scaleEffect(pulse ? 1.15 : 0.9)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}

private struct ToggleMock: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? Color.green : Color.white.opacity(0.25))
            .frame(width: 32, height: 18)
            .overlay(
                Circle()
                    .fill(.white)
                    .frame(width: 14, height: 14)
                    .padding(2),
                alignment: isOn ? .trailing : .leading
            )
    }
}

#Preview {
    WorkoutInterruptionTipView(onFinish: {})
}
