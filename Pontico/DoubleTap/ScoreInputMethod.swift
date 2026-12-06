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

    var id: String { rawValue }

    var title: String {
        switch self {
        case .swipe: return "Swipe"
        case .doubleHandTap: return "Double tap"
        }
    }

    var usesMotionDoubleTap: Bool {
        DoubleTapExperiment.isEnabled && self == .doubleHandTap
    }
}
