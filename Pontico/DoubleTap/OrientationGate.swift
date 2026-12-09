#if PONTICO_DOUBLE_TAP
import Foundation
import simd

/// Z-vs-gravity orientation gate used by both heuristic and CNN double-tap pipelines.
/// Open when the watch face is roughly vertical / tap-ready (angle between +Z and gravity ∈ [60°, 120°]).
enum OrientationGate {
    static let targetDeg: Double = 90.0
    static let toleranceDeg: Double = 30.0

    /// - Returns: `(isOpen, angleDeg)` where `angleDeg` is the angle between device +Z and gravity.
    static func evaluate(gravity: SIMD3<Double>) -> (isOpen: Bool, angleDeg: Double) {
        let norm = simd_length(gravity)
        guard norm > 1e-6 else { return (false, 999) }
        let gHat = gravity / norm
        let zDotG = gHat.z
        let angleDeg = acos(min(1, max(-1, zDotG))) * 180.0 / .pi
        let open = angleDeg >= (targetDeg - toleranceDeg)
            && angleDeg <= (targetDeg + toleranceDeg)
        return (open, angleDeg)
    }
}
#endif
