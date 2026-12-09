#if PONTICO_DOUBLE_TAP
import Foundation

struct DeviceMotionSample {
    var t: TimeInterval
    var ax, ay, az: Float
    var rx, ry, rz: Float
    var gx, gy, gz: Double
}

/// Fixed-capacity ring buffer for streaming device-motion samples.
final class MotionRingBuffer {
    private var storage: [DeviceMotionSample]
    private var head = 0
    private(set) var count = 0

    init(capacity: Int) {
        precondition(capacity > 0)
        storage = [DeviceMotionSample](
            repeating: DeviceMotionSample(t: 0, ax: 0, ay: 0, az: 0, rx: 0, ry: 0, rz: 0, gx: 0, gy: 0, gz: 0),
            count: capacity
        )
    }

    var capacity: Int { storage.count }

    func reset() {
        head = 0
        count = 0
    }

    func push(_ sample: DeviceMotionSample) {
        storage[head] = sample
        head = (head + 1) % storage.count
        if count < storage.count {
            count += 1
        }
    }

    /// Oldest → newest, length `n`. Requires `count >= n`.
    func snapshotLast(_ n: Int) -> [DeviceMotionSample] {
        precondition(n >= 0 && n <= count)
        guard n > 0 else { return [] }
        var result = [DeviceMotionSample]()
        result.reserveCapacity(n)
        let start = (head - n + storage.count * 2) % storage.count
        for i in 0..<n {
            result.append(storage[(start + i) % storage.count])
        }
        return result
    }
}
#endif
