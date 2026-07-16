import CoreMotion
import Foundation

struct MotionSample {
    let timestamp: TimeInterval
    let accZ: Double
    let gateOpen: Bool
}

/// Streaming port of the notebook double-tap heuristic (orientation gate → Z minima → prominence → pairing).
final class DoubleTapDetector {
    var thetaMaxDeg: Double = 40
    var minDepthG: Double = 2.0
    var minDistanceSamples: Int = 5
    var pairMaxSeconds: Double = 0.2
    var bufferCapacity: Int = 100
    var lookbackSamples: Int = 15
    var lookforwardSamples: Int = 3
    var cooldownSeconds: Double = 0.3
    var gateConsecutiveRequired: Int = 3

    var onDoubleTap: ((TimeInterval, TimeInterval) -> Void)?
    var onDebugSnapshot: ((DoubleTapDebugSnapshot) -> Void)?
    var onDebugEvent: ((String) -> Void)?

    private var samples: [MotionSample] = []
    private var lastMinIndex: Int?
    private var pendingMinIndex: Int?
    private var tapState: TapState = .idle
    private var cooldownUntil: TimeInterval = 0
    private var consecutiveGateOpen: Int = 0

    private var lastGateAngleDeg: Double = 0
    private var lastGateRawOpen: Bool = false
    private var lastAccZ: Double = 0
    private var lastGravity = (x: 0.0, y: 0.0, z: 0.0)
    private var lastProminenceG: Double?
    private var lastRejectedProminenceG: Double?
    private var singleTapCount = 0
    private var doubleTapCount = 0
    private var lastEvent = "—"

    private var sampleCounter = 0
    private let snapshotEverySamples = 10

    private enum TapState {
        case idle
        case waitingForSecondTap(firstTime: TimeInterval)
    }

    func reset() {
        samples.removeAll(keepingCapacity: true)
        lastMinIndex = nil
        pendingMinIndex = nil
        tapState = .idle
        cooldownUntil = 0
        consecutiveGateOpen = 0
        sampleCounter = 0
        lastProminenceG = nil
        lastRejectedProminenceG = nil
        singleTapCount = 0
        doubleTapCount = 0
        lastEvent = "reset"
        publishSnapshot(now: 0)
    }

    func process(_ motion: CMDeviceMotion) {
        let timestamp = motion.timestamp
        lastAccZ = motion.userAcceleration.z
        lastGravity = (motion.gravity.x, motion.gravity.y, motion.gravity.z)

        let gateOpen = isGateOpen(motion: motion)
        lastGateRawOpen = gateOpen
        updateGateHysteresis(gateOpen: gateOpen)

        let armed = gateOpen && consecutiveGateOpen >= gateConsecutiveRequired
        let sample = MotionSample(
            timestamp: timestamp,
            accZ: lastAccZ,
            gateOpen: armed
        )
        appendSample(sample)
        expireTapPair(at: timestamp)
        tryConfirmPendingMinimum()
        detectNewMinimum()

        sampleCounter += 1
        if sampleCounter % snapshotEverySamples == 0 {
            publishSnapshot(now: timestamp)
        }
    }

    // MARK: - Orientation gate

    private func isGateOpen(motion: CMDeviceMotion) -> Bool {
        let g = motion.gravity
        let mag = sqrt(g.x * g.x + g.y * g.y + g.z * g.z)
        guard mag > 1e-6 else {
            lastGateAngleDeg = 999
            return false
        }

        let xDotG = g.x / mag
        lastGateAngleDeg = acos(max(-1, min(1, xDotG))) * 180 / .pi
        return lastGateAngleDeg <= thetaMaxDeg && xDotG > 0
    }

    private func updateGateHysteresis(gateOpen: Bool) {
        if gateOpen {
            consecutiveGateOpen = min(consecutiveGateOpen + 1, gateConsecutiveRequired)
        } else {
            consecutiveGateOpen = 0
        }
    }

    // MARK: - Buffer

    private func appendSample(_ sample: MotionSample) {
        samples.append(sample)
        if samples.count > bufferCapacity {
            let overflow = samples.count - bufferCapacity
            samples.removeFirst(overflow)
            lastMinIndex = lastMinIndex.map { $0 - overflow }
            pendingMinIndex = pendingMinIndex.map { $0 - overflow }
            if let last = lastMinIndex, last < 0 { lastMinIndex = nil }
            if let pending = pendingMinIndex, pending < 0 { pendingMinIndex = nil }
        }
    }

    // MARK: - Local minima

    private func detectNewMinimum() {
        let n = samples.count
        guard n >= 3 else { return }

        let i = n - 2
        guard samples[i].gateOpen else { return }

        if let last = lastMinIndex, i - last < minDistanceSamples { return }

        let prev = samples[i - 1].accZ
        let curr = samples[i].accZ
        let next = samples[i + 1].accZ
        guard curr <= prev && curr <= next else { return }

        pendingMinIndex = i
        recordEvent("min candidate z=\(String(format: "%.2f", curr))")
    }

    private func tryConfirmPendingMinimum() {
        guard let i = pendingMinIndex else { return }
        let n = samples.count
        guard n > i + lookforwardSamples else { return }

        let prominence = prominence(at: i)
        pendingMinIndex = nil

        if prominence >= minDepthG {
            lastProminenceG = prominence
            lastMinIndex = i
            recordEvent("tap prom=\(String(format: "%.2f", prominence))g")
            onTapDetected(at: samples[i].timestamp)
        } else {
            lastRejectedProminenceG = prominence
            recordEvent("reject prom=\(String(format: "%.2f", prominence))g need \(minDepthG)")
        }
    }

    private func prominence(at index: Int) -> Double {
        let valley = samples[index].accZ
        let leftStart = max(0, index - lookbackSamples)
        let leftShoulder = samples[leftStart..<index].map(\.accZ).max() ?? valley
        let rightEnd = min(samples.count, index + lookforwardSamples + 1)
        let rightShoulder = samples[(index + 1)..<rightEnd].map(\.accZ).max() ?? valley
        return min(leftShoulder, rightShoulder) - valley
    }

    // MARK: - Tap pairing

    private func onTapDetected(at time: TimeInterval) {
        guard time >= cooldownUntil else {
            recordEvent("tap ignored (cooldown)")
            return
        }

        switch tapState {
        case .idle:
            singleTapCount += 1
            tapState = .waitingForSecondTap(firstTime: time)
            recordEvent("tap #\(singleTapCount) — wait 2nd")

        case .waitingForSecondTap(let t1):
            let dt = time - t1
            if dt <= pairMaxSeconds {
                emitDoubleTap(tap1: t1, tap2: time)
                tapState = .idle
            } else {
                singleTapCount += 1
                tapState = .waitingForSecondTap(firstTime: time)
                recordEvent("tap #\(singleTapCount) — 1st expired")
            }
        }
    }

    private func expireTapPair(at now: TimeInterval) {
        guard case .waitingForSecondTap(let t1) = tapState else { return }
        if now - t1 > pairMaxSeconds {
            tapState = .idle
            recordEvent("pair timeout")
        }
    }

    private func emitDoubleTap(tap1: TimeInterval, tap2: TimeInterval) {
        cooldownUntil = tap2 + cooldownSeconds
        doubleTapCount += 1
        let dtMs = Int((tap2 - tap1) * 1000)
        recordEvent("DOUBLE TAP #\(doubleTapCount) Δ\(dtMs)ms")
        onDoubleTap?(tap1, tap2)
    }

    private func recordEvent(_ message: String) {
        lastEvent = message
        onDebugEvent?(message)
    }

    private func publishSnapshot(now: TimeInterval) {
        let stateLabel: String
        switch tapState {
        case .idle:
            stateLabel = "idle"
        case .waitingForSecondTap:
            stateLabel = "wait2"
        }

        let snapshot = DoubleTapDebugSnapshot(
            accZ: lastAccZ,
            gravityX: lastGravity.x,
            gravityY: lastGravity.y,
            gravityZ: lastGravity.z,
            gateAngleDeg: lastGateAngleDeg,
            gateRawOpen: lastGateRawOpen,
            gateArmed: lastGateRawOpen && consecutiveGateOpen >= gateConsecutiveRequired,
            gateStreak: consecutiveGateOpen,
            tapStateLabel: stateLabel,
            lastProminenceG: lastProminenceG,
            lastRejectedProminenceG: lastRejectedProminenceG,
            pendingMinimum: pendingMinIndex != nil,
            inCooldown: now > 0 && now < cooldownUntil,
            singleTapCount: singleTapCount,
            doubleTapCount: doubleTapCount,
            lastEvent: lastEvent
        )
        onDebugSnapshot?(snapshot)
    }
}
