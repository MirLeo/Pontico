import Foundation

/// Flip to `true` and rebuild when you want double-tap scoring in Settings.
/// Leave `false` for every shipping build (Xcode Run, TestFlight, App Store).
enum DoubleTapExperiment {
    static let isEnabled = false
}

/// How the wearer scores a point.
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
        DoubleTapExperiment.isEnabled && motionDetectorKind != nil
    }

    var motionDetectorKind: DoubleTapDetectorKind? {
        switch self {
        case .swipe: return nil
        case .doubleHandTap: return .heuristic
        case .doubleHandTapML: return .cnn
        }
    }
}
