import Foundation

/// Standard singles scoring: game points (love→40→deuce→Ad), games per set, tiebreak at 6–6, best-of-3 sets.
struct TennisMatchState: Codable, Equatable {
    var homePoints: Int = 0
    var awayPoints: Int = 0
    var homeGames: Int = 0
    var awayGames: Int = 0
    var homeSets: Int = 0
    var awaySets: Int = 0
    var inTiebreak: Bool = false
    var tiebreakHome: Int = 0
    var tiebreakAway: Int = 0

    /// First to 2 sets wins the match (best of 3).
    static let setsToWinMatch = 2

    var matchComplete: Bool {
        homeSets >= Self.setsToWinMatch || awaySets >= Self.setsToWinMatch
    }

    static func gameWinner(home: Int, away: Int) -> Int? {
        if home >= 4 && home - away >= 2 { return 0 }
        if away >= 4 && away - home >= 2 { return 1 }
        return nil
    }

    static func tiebreakWinner(home: Int, away: Int) -> Int? {
        if home >= 7 && home - away >= 2 { return 0 }
        if away >= 7 && away - home >= 2 { return 1 }
        return nil
    }

    /// Primary line for the scoreboard (point score or tiebreak points).
    func primaryLabel(isHome: Bool) -> String {
        if matchComplete {
            return isHome ? (homeSets > awaySets ? "Won" : "\(homeSets)") : (awaySets > homeSets ? "Won" : "\(awaySets)")
        }
        if inTiebreak {
            return isHome ? "\(tiebreakHome)" : "\(tiebreakAway)"
        }
        let h = homePoints
        let a = awayPoints
        if h >= 3 && a >= 3 {
            if h == a { return "40" }
            if h > a { return isHome ? "Ad" : "40" }
            return isHome ? "40" : "Ad"
        }
        let labels = ["0", "15", "30", "40"]
        return isHome ? labels[min(h, 3)] : labels[min(a, 3)]
    }

    mutating func addPoint(isHome: Bool) {
        if matchComplete { return }
        if inTiebreak {
            if isHome { tiebreakHome += 1 } else { tiebreakAway += 1 }
            if let winner = Self.tiebreakWinner(home: tiebreakHome, away: tiebreakAway) {
                finishSetAfterTiebreak(winner: winner)
            }
            return
        }
        if isHome { homePoints += 1 } else { awayPoints += 1 }
        if let winner = Self.gameWinner(home: homePoints, away: awayPoints) {
            applyGameWon(by: winner)
        }
    }

    private mutating func applyGameWon(by winner: Int) {
        if winner == 0 { homeGames += 1 } else { awayGames += 1 }
        homePoints = 0
        awayPoints = 0

        if homeGames == 6 && awayGames == 6 {
            inTiebreak = true
            tiebreakHome = 0
            tiebreakAway = 0
            return
        }

        if homeGames >= 6 && homeGames - awayGames >= 2 {
            finishSetFromGames(winner: 0)
        } else if awayGames >= 6 && awayGames - homeGames >= 2 {
            finishSetFromGames(winner: 1)
        }
    }

    private mutating func finishSetFromGames(winner: Int) {
        if winner == 0 { homeSets += 1 } else { awaySets += 1 }
        homeGames = 0
        awayGames = 0
        inTiebreak = false
        tiebreakHome = 0
        tiebreakAway = 0
    }

    private mutating func finishSetAfterTiebreak(winner: Int) {
        if winner == 0 { homeSets += 1 } else { awaySets += 1 }
        homeGames = 0
        awayGames = 0
        inTiebreak = false
        tiebreakHome = 0
        tiebreakAway = 0
        homePoints = 0
        awayPoints = 0
    }
}

extension TennisMatchState {
    func detailLine(isHome: Bool) -> String {
        if matchComplete {
            return "Final \(homeSets)–\(awaySets) sets"
        }
        if inTiebreak {
            return "Tiebreak · \(homeSets)–\(awaySets) sets"
        }
        let g = isHome ? homeGames : awayGames
        return "\(g) games · \(homeSets)–\(awaySets) sets"
    }
}
