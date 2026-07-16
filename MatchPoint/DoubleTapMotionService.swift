import Combine
import CoreMotion
import Foundation

/// Runs `DoubleTapDetector` on device-motion updates when double-hand-tap input is enabled.
final class DoubleTapMotionService: ObservableObject {
    @Published private(set) var debugSnapshot = DoubleTapDebugSnapshot.empty

    private let motionManager = CMMotionManager()
    private let detector = DoubleTapDetector()
    private let motionQueue: OperationQueue = {
        let q = OperationQueue()
        q.name = "MatchPoint.DoubleTapMotion"
        q.maxConcurrentOperationCount = 1
        return q
    }()

    var onDoubleTap: (() -> Void)?

    /// When true, throttled lines appear in the Xcode console (subsystem `com.mirleo.MatchPoint`, category `DoubleTap`).
    var consoleLoggingEnabled = false

    private(set) var isRunning = false
    private var lastConsoleLogTime: TimeInterval = 0
    private let consoleLogInterval: TimeInterval = 0.5

    init() {
        detector.onDoubleTap = { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.onDoubleTap?()
            }
        }

        detector.onDebugSnapshot = { [weak self] snapshot in
            guard let self else { return }
            DispatchQueue.main.async {
                var merged = snapshot
                merged.isRunning = self.isRunning
                merged.motionAvailable = self.motionManager.isDeviceMotionAvailable
                self.debugSnapshot = merged
                self.maybeLogToConsole(merged)
            }
        }

        detector.onDebugEvent = { [weak self] message in
            guard let self, self.consoleLoggingEnabled else { return }
            DoubleTapDebugLog.info(message)
        }
    }

    /// Start motion when scoring uses double tap and/or debug monitoring is on.
    func setActive(_ active: Bool) {
        if active {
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

        detector.reset()
        motionManager.deviceMotionUpdateInterval = 1.0 / 100.0
        motionManager.startDeviceMotionUpdates(to: motionQueue) { [weak self] motion, error in
            guard let self else { return }
            if let error {
                DoubleTapDebugLog.info("motion error: \(error.localizedDescription)")
                return
            }
            guard let motion else { return }
            self.detector.process(motion)
        }
        isRunning = true
        DoubleTapDebugLog.info("motion started")
        DispatchQueue.main.async {
            var s = self.debugSnapshot
            s.isRunning = true
            s.motionAvailable = true
            s.lastEvent = "motion started"
            self.debugSnapshot = s
        }
    }

    private func stop() {
        guard isRunning else { return }
        motionManager.stopDeviceMotionUpdates()
        detector.reset()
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
