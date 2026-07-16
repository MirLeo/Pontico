import CoreML
import CoreMotion
import Foundation
import simd

/// Streaming double-tap detector: Z-orientation gate → hop-scheduled Core ML CNN → debounce.
final class DoubleTapCNNDetector {
    let sampleRateHz: Double = 100.0
    let windowSamples: Int = 100
    let hopSeconds: Double = 0.1
    let tapProbabilityThreshold: Float = 0.5
    let refractorySeconds: Double = 0.4
    let minConsecutivePositiveHops: Int = 2

    var onDoubleTap: ((TimeInterval) -> Void)?
    var onDebugSnapshot: ((DoubleTapDebugSnapshot) -> Void)?
    var onDebugEvent: ((String) -> Void)?

    private let buffer: MotionRingBuffer
    private var model: MLModel?
    private var sensorWindow: MLMultiArray?

    private var lastInferTime: TimeInterval = 0
    private var consecutiveHits = 0
    private var lastFireTime: TimeInterval = -.infinity

    private var lastGateAngleDeg: Double = 0
    private var lastGateRawOpen = false
    private var lastAccZ: Double = 0
    private var lastGravity = (x: 0.0, y: 0.0, z: 0.0)
    private var lastProbability: Float = 0
    private var doubleTapCount = 0
    private var lastEvent = "—"
    private var inCooldown = false

    private var sampleCounter = 0
    private let snapshotEverySamples = 10

    init() {
        buffer = MotionRingBuffer(capacity: windowSamples + 20)
        loadModel()
    }

    func reset() {
        buffer.reset()
        lastInferTime = 0
        consecutiveHits = 0
        lastFireTime = -.infinity
        lastProbability = 0
        lastGateAngleDeg = 0
        lastGateRawOpen = false
        lastAccZ = 0
        lastGravity = (0, 0, 0)
        doubleTapCount = 0
        lastEvent = "reset"
        inCooldown = false
        sampleCounter = 0
        publishSnapshot(now: 0)
    }

    func process(_ motion: CMDeviceMotion) {
        let timestamp = motion.timestamp
        let ua = motion.userAcceleration
        let rr = motion.rotationRate
        let g = motion.gravity

        lastAccZ = ua.z
        lastGravity = (g.x, g.y, g.z)

        let gate = OrientationGate.evaluate(gravity: SIMD3(g.x, g.y, g.z))
        lastGateAngleDeg = gate.angleDeg
        lastGateRawOpen = gate.isOpen

        let sample = DeviceMotionSample(
            t: timestamp,
            ax: Float(ua.x), ay: Float(ua.y), az: Float(ua.z),
            rx: Float(rr.x), ry: Float(rr.y), rz: Float(rr.z),
            gx: g.x, gy: g.y, gz: g.z
        )
        buffer.push(sample)

        inCooldown = timestamp - lastFireTime < refractorySeconds

        guard buffer.count >= windowSamples else {
            sampleCounter += 1
            if sampleCounter % snapshotEverySamples == 0 {
                publishSnapshot(now: timestamp)
            }
            return
        }

        guard timestamp - lastInferTime >= hopSeconds else {
            sampleCounter += 1
            if sampleCounter % snapshotEverySamples == 0 {
                publishSnapshot(now: timestamp)
            }
            return
        }
        lastInferTime = timestamp

        guard gate.isOpen else {
            consecutiveHits = 0
            lastProbability = 0
            sampleCounter += 1
            if sampleCounter % snapshotEverySamples == 0 {
                publishSnapshot(now: timestamp)
            }
            return
        }

        let window = buffer.snapshotLast(windowSamples)
        let prob = predict(window: window)
        lastProbability = prob
        let hit = prob > tapProbabilityThreshold

        if hit {
            consecutiveHits += 1
            recordEvent(String(format: "hit p=%.2f ×%d", prob, consecutiveHits))
        } else {
            consecutiveHits = 0
        }

        if consecutiveHits >= minConsecutivePositiveHops,
           timestamp - lastFireTime >= refractorySeconds {
            lastFireTime = timestamp
            consecutiveHits = 0
            doubleTapCount += 1
            inCooldown = true
            recordEvent("DOUBLE TAP #\(doubleTapCount) p=\(String(format: "%.2f", prob))")
            onDoubleTap?(timestamp)
        }

        sampleCounter += 1
        if sampleCounter % snapshotEverySamples == 0 || hit {
            publishSnapshot(now: timestamp)
        }
    }

    // MARK: - Core ML

    private func loadModel() {
        // Xcode compiles TapCNN.mlpackage → TapCNN.mlmodelc at build time.
        // Runtime MLModel.compileModel(at:) is unavailable on watchOS.
        guard let url = Bundle.main.url(forResource: "TapCNN", withExtension: "mlmodelc") else {
            lastEvent = "model missing"
            onDebugEvent?("TapCNN.mlmodelc not found in bundle")
            return
        }
        do {
            model = try MLModel(contentsOf: url)
            sensorWindow = try MLMultiArray(shape: [1, 6, NSNumber(value: windowSamples)], dataType: .float32)
            lastEvent = "model ready"
        } catch {
            lastEvent = "model load failed"
            onDebugEvent?("TapCNN load error: \(error.localizedDescription)")
        }
    }

    private func predict(window: [DeviceMotionSample]) -> Float {
        guard let model, let sensorWindow else { return 0 }
        packSensorWindow(window, into: sensorWindow)
        do {
            let input = try MLDictionaryFeatureProvider(dictionary: [
                "sensor_window": MLFeatureValue(multiArray: sensorWindow)
            ])
            let output = try model.prediction(from: input)
            return probability(from: output)
        } catch {
            recordEvent("predict err: \(error.localizedDescription)")
            return 0
        }
    }

    private func packSensorWindow(_ window: [DeviceMotionSample], into array: MLMultiArray) {
        precondition(window.count == windowSamples)
        for t in 0..<windowSamples {
            let s = window[t]
            array[[0, 0, t] as [NSNumber]] = NSNumber(value: s.ax)
            array[[0, 1, t] as [NSNumber]] = NSNumber(value: s.ay)
            array[[0, 2, t] as [NSNumber]] = NSNumber(value: s.az)
            array[[0, 3, t] as [NSNumber]] = NSNumber(value: s.rx)
            array[[0, 4, t] as [NSNumber]] = NSNumber(value: s.ry)
            array[[0, 5, t] as [NSNumber]] = NSNumber(value: s.rz)
        }
    }

    private func probability(from output: MLFeatureProvider) -> Float {
        guard let value = output.featureValue(for: "tap_probability") else { return 0 }
        if let multi = value.multiArrayValue {
            return multi[0].floatValue
        }
        return Float(value.doubleValue)
    }

    // MARK: - Debug

    private func recordEvent(_ message: String) {
        lastEvent = message
        onDebugEvent?(message)
    }

    private func publishSnapshot(now: TimeInterval) {
        let snapshot = DoubleTapDebugSnapshot(
            detectorKind: .cnn,
            accZ: lastAccZ,
            gravityX: lastGravity.x,
            gravityY: lastGravity.y,
            gravityZ: lastGravity.z,
            gateAngleDeg: lastGateAngleDeg,
            gateRawOpen: lastGateRawOpen,
            gateArmed: lastGateRawOpen,
            gateStreak: lastGateRawOpen ? 1 : 0,
            tapStateLabel: consecutiveHits > 0 ? "hit×\(consecutiveHits)" : "idle",
            lastProminenceG: nil,
            lastRejectedProminenceG: nil,
            pendingMinimum: false,
            inCooldown: inCooldown || (now > 0 && now - lastFireTime < refractorySeconds),
            singleTapCount: consecutiveHits,
            doubleTapCount: doubleTapCount,
            lastEvent: lastEvent,
            tapProbability: lastProbability,
            consecutiveHits: consecutiveHits
        )
        onDebugSnapshot?(snapshot)
    }
}
