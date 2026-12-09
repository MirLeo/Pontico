#if PONTICO_DOUBLE_TAP
import Combine
import CoreMotion
import Foundation

/// Runs heuristic or Core ML double-tap detection on device-motion updates.
final class DoubleTapMotionService: ObservableObject {
    @Published private(set) var debugSnapshot = DoubleTapDebugSnapshot.empty

    private let motionManager = CMMotionManager()
    private let heuristicDetector = DoubleTapDetector()
    private let cnnDetector = DoubleTapCNNDetector()
    private let motionQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "Pontico.DoubleTapMotion"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()

    var onDoubleTap: (() -> Void)?

    /// When true, throttled lines appear in the Xcode console (subsystem `com.mirleo.Pontico`, category `DoubleTap`).
    var consoleLoggingEnabled = false

    private(set) var isRunning = false
    private(set) var detectorKind: DoubleTapDetectorKind = .heuristic
    private var lastConsoleLogTime: TimeInterval = 0
    private let consoleLogInterval: TimeInterval = 0.5

    init() {
        heuristicDetector.onDoubleTap = { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.onDoubleTap?()
            }
        }
        cnnDetector.onDoubleTap = { [weak self] _ in
            DispatchQueue.main.async {
                self?.onDoubleTap?()
            }
        }

        let publishSnapshot: (DoubleTapDebugSnapshot) -> Void = { [weak self] snapshot in
            guard let self else { return }
            DispatchQueue.main.async {
                var merged = snapshot
                merged.isRunning = self.isRunning
                merged.motionAvailable = self.motionManager.isDeviceMotionAvailable
                self.debugSnapshot = merged
                self.maybeLogToConsole(merged)
            }
        }
        heuristicDetector.onDebugSnapshot = publishSnapshot
        cnnDetector.onDebugSnapshot = publishSnapshot

        let publishEvent: (String) -> Void = { [weak self] message in
            guard let self, self.consoleLoggingEnabled else { return }
            DoubleTapDebugLog.info(message)
        }
        heuristicDetector.onDebugEvent = publishEvent
        cnnDetector.onDebugEvent = publishEvent
    }

    /// Start/stop motion and select the heuristic or Core ML detector.
    func setActive(_ active: Bool, detectorKind: DoubleTapDetectorKind = .heuristic) {
        if active {
            if isRunning, self.detectorKind != detectorKind {
                stop()
            }
            self.detectorKind = detectorKind
            start()
        } else {
            stop()
        }
    }

    private func start() {
        guard !isRunning else { return }
        guard motionManager.isDeviceMotionAvailable else {
            DispatchQueue.main.async {
                self.debugSnapshot.motionAvailable = false
                self.debugSnapshot.lastEvent = "no motion HW"
            }
            DoubleTapDebugLog.info("Device motion unavailable")
            return
        }

        heuristicDetector.reset()
        cnnDetector.reset()
        motionManager.deviceMotionUpdateInterval = 1.0 / 100.0
        motionManager.startDeviceMotionUpdates(
            using: .xArbitraryZVertical,
            to: motionQueue
        ) { [weak self] motion, error in
            guard let self else { return }
            if let error {
                DoubleTapDebugLog.info("motion error: \(error.localizedDescription)")
                return
            }
            guard let motion else { return }
            switch self.detectorKind {
            case .heuristic:
                self.heuristicDetector.process(motion)
            case .cnn:
                self.cnnDetector.process(motion)
            }
        }
        isRunning = true
        DoubleTapDebugLog.info("motion started (\(detectorKind.rawValue))")
        DispatchQueue.main.async {
            var s = self.debugSnapshot
            s.isRunning = true
            s.motionAvailable = true
            s.detectorKind = self.detectorKind
            s.lastEvent = "motion started"
            self.debugSnapshot = s
        }
    }

    private func stop() {
        guard isRunning else { return }
        motionManager.stopDeviceMotionUpdates()
        heuristicDetector.reset()
        cnnDetector.reset()
        isRunning = false
        DoubleTapDebugLog.info("motion stopped")
        DispatchQueue.main.async {
            var s = DoubleTapDebugSnapshot.empty
            s.lastEvent = "motion stopped"
            self.debugSnapshot = s
        }
    }

    private func maybeLogToConsole(_ snapshot: DoubleTapDebugSnapshot) {
        guard consoleLoggingEnabled else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastConsoleLogTime >= consoleLogInterval else { return }
        lastConsoleLogTime = now
        DoubleTapDebugLog.snapshot(snapshot)
    }

    deinit {
        stop()
    }
}
#endif
