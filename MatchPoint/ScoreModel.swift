import Combine
import Foundation

final class ScoreModel: ObservableObject {
    @Published private(set) var homeScore: Int = 0
    @Published private(set) var awayScore: Int = 0

    private var history: [(home: Int, away: Int)] = []
    private let defaults = UserDefaults.standard
    private let homeKey = "MatchPoint.score.home"
    private let awayKey = "MatchPoint.score.away"
    private let historyKey = "MatchPoint.score.history"

    init() {
        load()
    }

    var canUndo: Bool { !history.isEmpty }

    func pointHome() {
        pushHistory()
        homeScore += 1
        save()
    }

    func pointAway() {
        pushHistory()
        awayScore += 1
        save()
    }

    func undo() {
        guard let last = history.popLast() else { return }
        homeScore = last.home
        awayScore = last.away
        save()
    }

    func reset() {
        homeScore = 0
        awayScore = 0
        history.removeAll()
        save()
    }

    private func pushHistory() {
        history.append((homeScore, awayScore))
        if history.count > 50 {
            history.removeFirst(history.count - 50)
        }
    }

    private func save() {
        defaults.set(homeScore, forKey: homeKey)
        defaults.set(awayScore, forKey: awayKey)
        let pairs = history.map { [$0.home, $0.away] }
        if let data = try? JSONEncoder().encode(pairs) {
            defaults.set(data, forKey: historyKey)
        }
    }

    private func load() {
        if defaults.object(forKey: homeKey) != nil {
            homeScore = defaults.integer(forKey: homeKey)
        }
        if defaults.object(forKey: awayKey) != nil {
            awayScore = defaults.integer(forKey: awayKey)
        }
        guard let data = defaults.data(forKey: historyKey),
              let pairs = try? JSONDecoder().decode([[Int]].self, from: data)
        else {
            return
        }
        history = pairs.compactMap { pair in
            guard pair.count == 2 else { return nil }
            return (pair[0], pair[1])
        }
    }
}
