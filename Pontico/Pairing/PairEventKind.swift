import Foundation

/// The three actions that get mirrored between paired watches through CloudKit.
enum PairEventKind: String, Codable {
    case point
    case undo
    case reset
}
