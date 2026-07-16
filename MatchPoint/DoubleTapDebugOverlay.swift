import SwiftUI

struct DoubleTapDebugOverlay: View {
    let snapshot: DoubleTapDebugSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle()
                    .fill(snapshot.gateArmed ? Color.green : Color.red)
                    .frame(width: 6, height: 6)
                Text(snapshot.gateArmed ? "GATE" : "gate off")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
            }
            Text("∠ \(snapshot.gateAngleDeg, specifier: "%.0f")°  z \(snapshot.accZ, specifier: "%+.2f")g")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
            Text("\(snapshot.tapStateLabel)  taps \(snapshot.singleTapCount)/\(snapshot.doubleTapCount)")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
            if let prom = snapshot.lastProminenceG {
                Text("prom \(prom, specifier: "%.2f")g")
                    .font(.system(size: 9, design: .monospaced))
            }
            if let reject = snapshot.lastRejectedProminenceG {
                Text("rej \(reject, specifier: "%.2f")g")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.orange)
            }
            Text(snapshot.lastEvent)
                .font(.system(size: 8, design: .monospaced))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .padding(6)
        .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 8))
        .allowsHitTesting(false)
    }
}

#Preview {
    DoubleTapDebugOverlay(snapshot: DoubleTapDebugSnapshot(
        isRunning: true,
        accZ: -2.4,
        gateAngleDeg: 22,
        gateArmed: true,
        gateStreak: 3,
        tapStateLabel: "wait2",
        lastProminenceG: 2.1,
        singleTapCount: 1,
        doubleTapCount: 0,
        lastEvent: "tap #1 — wait 2nd"
    ))
}
