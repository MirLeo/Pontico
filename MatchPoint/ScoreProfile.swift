import Foundation

enum ScoreProfile: String, CaseIterable, Codable, Identifiable {
    case general
    case tennis
    case padel
    case pickleball

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .tennis: return "Tennis"
        case .padel: return "Padel"
        case .pickleball: return "Pickleball"
        }
    }

    var symbolName: String {
        switch self {
        case .general: return "sportscourt"
        case .tennis: return "figure.tennis"
        case .padel: return "figure.racquetball"
        case .pickleball: return "figure.pickleball"
        }
    }
}
