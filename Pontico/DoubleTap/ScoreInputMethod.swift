#if PONTICO_DOUBLE_TAP
import Foundation

/// How the wearer scores a point.
/// Compiled only when `PONTICO_DOUBLE_TAP` is set in Swift Active Compilation Conditions.
enum ScoreInputMethod: String, CaseIterable, Codable, Identifiable {
    case swipe
    case doubleHandTap
    case doubleHandTapML

    var id: String { rawValue }

    var title: String {
        switch self {
        case .swipe: return "Swipe"
        case .doubleHandTap: return "Double tap"
        case .doubleHandTapML: return "Double tap (ML)"
        }
    }

    /// Whether this input method needs Core Motion double-tap detection.
    var usesMotionDoubleTap: Bool {
        motionDetectorKind != nil
    }

    var motionDetectorKind: DoubleTapDetectorKind? {
        switch self {
        case .swipe: return nil
        case .doubleHandTap: return .heuristic
        case .doubleHandTapML: return .cnn
        }
    }
}
#endif
