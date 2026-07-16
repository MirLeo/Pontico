import Foundation

enum ScoreInputMethod: String, CaseIterable, Codable, Identifiable {
    case swipe
    case doubleHandTap
    case doubleHandTapML

    var id: String { rawValue }

    var title: String {
        switch self {
        case .swipe: return "Swipe"
        case .doubleHandTap: return "Double hand tap"
        case .doubleHandTapML: return "Double hand tap (ML)"
        }
    }

    /// Whether this input method needs Core Motion double-tap detection.
    var usesMotionDoubleTap: Bool {
        switch self {
        case .swipe: return false
        case .doubleHandTap, .doubleHandTapML: return true
        }
    }

    var motionDetectorKind: DoubleTapDetectorKind? {
        switch self {
        case .swipe: return nil
        case .doubleHandTap: return .heuristic
        case .doubleHandTapML: return .cnn
        }
    }
}
