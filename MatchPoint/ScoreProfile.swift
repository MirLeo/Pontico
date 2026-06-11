import Foundation

enum ScoreProfile: String, CaseIterable, Codable, Identifiable {
    case general
    case tennis

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .tennis: return "Tennis"
        }
    }
}
