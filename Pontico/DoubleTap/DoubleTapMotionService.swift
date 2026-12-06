import Combine
import CoreMotion
import Foundation

/// Runs heuristic double-tap detection on device-motion updates.
final class DoubleTapMotionService: ObservableObject {
    private let motionManager = CMMotionManager()
    private let detector = DoubleTapDetector()
    private let motionQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "Pontico.DoubleTapMotion"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()

    var onDoubleTap: (() -> Void)?
    private(set) var isRunning = false

    init() {
        detector.onDoubleTap = { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.onDoubleTap?()
            }
        }
    }

    func setActive(_ active: Bool) {
        if active {
            start()
        } else {
            stop()
        }
    }

    private func start() {
        guard !isRunning else { return }
        guard motionManager.isDeviceMotionAvailable else { return }

        detector.reset()
        motionManager.deviceMotionUpdateInterval = 1.0 / 100.0
        motionManager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: motionQueue) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.detector.process(motion)
        }
        isRunning = true
    }

    private func stop() {
        guard isRunning else { return }
        motionManager.stopDeviceMotionUpdates()
        detector.reset()
        isRunning = false
    }

    deinit {
        stop()
    }
}
