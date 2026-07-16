import Foundation

enum ScoreInputMethod: String, CaseIterable, Codable, Identifiable {
    case swipe
    case doubleHandTap

    var id: String { rawValue }

    var title: String {
        switch self {
        case .swipe: return "Swipe"
        case .doubleHandTap: return "Double hand tap"
        }
    }
}
