import SwiftUI

struct DoubleTapDebugOverlay: View {
    let snapshot: DoubleTapDebugSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle()
                    .fill(snapshot.gateArmed ? Color.green : Color.red)
                    .frame(width: 6, height: 6)
                Text(gateLabel)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                Text(modeTag)
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))
            }
            Text("∠ \(snapshot.gateAngleDeg, specifier: "%.0f")°  z \(snapshot.accZ, specifier: "%+.2f")g")
                .font(.system(size: 9, weight: .medium, design: .monospaced))

            switch snapshot.detectorKind {
            case .heuristic:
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
            case .cnn:
                Text("p \(snapshot.tapProbability, specifier: "%.2f")  hits \(snapshot.consecutiveHits)  taps \(snapshot.doubleTapCount)")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                if snapshot.inCooldown {
                    Text("cooldown")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.orange)
                }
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

    private var gateLabel: String {
        switch snapshot.detectorKind {
        case .heuristic:
            return snapshot.gateArmed ? "GATE" : "gate off"
        case .cnn:
            return snapshot.gateArmed ? "GATE" : "gate off"
        }
    }

    private var modeTag: String {
        switch snapshot.detectorKind {
        case .heuristic: return "HEUR"
        case .cnn: return "ML"
        }
    }
}

#Preview("Heuristic") {
    DoubleTapDebugOverlay(snapshot: DoubleTapDebugSnapshot(
        isRunning: true,
        detectorKind: .heuristic,
        accZ: -2.4,
        gateAngleDeg: 88,
        gateArmed: true,
        gateStreak: 3,
        tapStateLabel: "wait2",
        lastProminenceG: 2.1,
        singleTapCount: 1,
        doubleTapCount: 0,
        lastEvent: "tap #1 — wait 2nd"
    ))
}

#Preview("ML") {
    DoubleTapDebugOverlay(snapshot: DoubleTapDebugSnapshot(
        isRunning: true,
        detectorKind: .cnn,
        accZ: -1.2,
        gateAngleDeg: 95,
        gateArmed: true,
        tapStateLabel: "hit×2",
        doubleTapCount: 1,
        lastEvent: "DOUBLE TAP #1 p=0.87",
        tapProbability: 0.87,
        consecutiveHits: 2
    ))
}
