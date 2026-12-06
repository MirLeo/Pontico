import Foundation

/// Lightweight score payload shared between the watch app and Smart Stack widget.
struct MatchSnapshot: Codable, Equatable {
    var profile: String
    var sportTitle: String
    var isActive: Bool
    var homePrimary: String
    var awayPrimary: String
    var matchDetail: String
    var updatedAt: Date

    static let empty = MatchSnapshot(
        profile: ScoreProfile.tennis.rawValue,
        sportTitle: ScoreProfile.tennis.title,
        isActive: false,
        homePrimary: "0",
        awayPrimary: "0",
        matchDetail: "No match in progress",
        updatedAt: .distantPast
    )
}
