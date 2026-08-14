import Foundation

/// Simplified rally scoring: games to 11 (win by 2), best of 3 games. Serve/side-out tracking is
/// intentionally omitted — this is a quick tap-to-score counter, not an official referee tool.
struct PickleballMatchState: Codable, Equatable {
    var homePoints: Int = 0
    var awayPoints: Int = 0
    var homeGames: Int = 0
    var awayGames: Int = 0

    static let pointsToWinGame = 11
    static let winMargin = 2
    static let gamesToWinMatch = 2

    var matchComplete: Bool {
        homeGames >= Self.gamesToWinMatch || awayGames >= Self.gamesToWinMatch
    }

    static func gameWinner(home: Int, away: Int) -> Int? {
        if home >= pointsToWinGame && home - away >= winMargin { return 0 }
        if away >= pointsToWinGame && away - home >= winMargin { return 1 }
        return nil
    }

    func primaryLabel(isHome: Bool) -> String {
        if matchComplete {
            return isHome ? (homeGames > awayGames ? "Won" : "\(homeGames)") : (awayGames > homeGames ? "Won" : "\(awayGames)")
        }
        return isHome ? "\(homePoints)" : "\(awayPoints)"
    }

    func detailLine(isHome: Bool) -> String {
        if matchComplete {
            return "Final \(homeGames)–\(awayGames) games"
        }
        return "\(homeGames)–\(awayGames) games"
    }

    mutating func addPoint(isHome: Bool) {
        if matchComplete { return }
        if isHome { homePoints += 1 } else { awayPoints += 1 }
        if let winner = Self.gameWinner(home: homePoints, away: awayPoints) {
            applyGameWon(by: winner)
        }
    }

    private mutating func applyGameWon(by winner: Int) {
        if winner == 0 { homeGames += 1 } else { awayGames += 1 }
        homePoints = 0
        awayPoints = 0
    }
}
