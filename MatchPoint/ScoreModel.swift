import Combine
import Foundation

final class ScoreModel: ObservableObject {
    @Published private(set) var profile: ScoreProfile = .general

    /// Optional HealthKit workout session (see `WorkoutSessionManager`) for workout-style background behavior during play.
    @Published private(set) var keepWatchActiveWithWorkoutSession = false

    @Published private(set) var inputMethod: ScoreInputMethod = .swipe

    /// Live double-tap diagnostics overlay + console logging (see Mode → Input).
    @Published private(set) var debugDoubleTapMonitoring = false

    @Published private(set) var homeScore: Int = 0
    @Published private(set) var awayScore: Int = 0

    @Published private(set) var tennis = TennisMatchState()

    private var generalHistory: [(home: Int, away: Int)] = []
    private var tennisHistory: [TennisMatchState] = []

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let profile = "MatchPoint.profile"
        static let keepWorkoutSession = "MatchPoint.keepWorkoutSession"
        static let inputMethod = "MatchPoint.inputMethod"
        static let debugDoubleTapMonitoring = "MatchPoint.debugDoubleTapMonitoring"
        static let generalHome = "MatchPoint.general.home"
        static let generalAway = "MatchPoint.general.away"
        static let generalHistory = "MatchPoint.general.history"
        static let tennisState = "MatchPoint.tennis.state"
        static let tennisHistory = "MatchPoint.tennis.history"
        static let legacyHome = "MatchPoint.score.home"
        static let legacyAway = "MatchPoint.score.away"
        static let legacyHistory = "MatchPoint.score.history"
    }

    init() {
        load()
    }

    var canUndo: Bool {
        switch profile {
        case .general: return !generalHistory.isEmpty
        case .tennis: return !tennisHistory.isEmpty
        }
    }

    func setProfile(_ newProfile: ScoreProfile) {
        profile = newProfile
        defaults.set(newProfile.rawValue, forKey: Keys.profile)
    }

    func setKeepWatchActiveWithWorkoutSession(_ enabled: Bool) {
        guard enabled != keepWatchActiveWithWorkoutSession else { return }
        keepWatchActiveWithWorkoutSession = enabled
        defaults.set(enabled, forKey: Keys.keepWorkoutSession)
    }

    func setInputMethod(_ method: ScoreInputMethod) {
        guard method != inputMethod else { return }
        inputMethod = method
        defaults.set(method.rawValue, forKey: Keys.inputMethod)
    }

    func setDebugDoubleTapMonitoring(_ enabled: Bool) {
        guard enabled != debugDoubleTapMonitoring else { return }
        debugDoubleTapMonitoring = enabled
        defaults.set(enabled, forKey: Keys.debugDoubleTapMonitoring)
    }

    func pointHome() {
        switch profile {
        case .general:
            pushGeneralHistory()
            homeScore += 1
            saveGeneral()
        case .tennis:
            guard !tennis.matchComplete else { return }
            pushTennisHistory()
            var next = tennis
            next.addPoint(isHome: true)
            tennis = next
            saveTennis()
        }
    }

    func pointAway() {
        switch profile {
        case .general:
            pushGeneralHistory()
            awayScore += 1
            saveGeneral()
        case .tennis:
            guard !tennis.matchComplete else { return }
            pushTennisHistory()
            var next = tennis
            next.addPoint(isHome: false)
            tennis = next
            saveTennis()
        }
    }

    func undo() {
        switch profile {
        case .general:
            guard let last = generalHistory.popLast() else { return }
            homeScore = last.home
            awayScore = last.away
            saveGeneral()
        case .tennis:
            guard let last = tennisHistory.popLast() else { return }
            tennis = last
            saveTennis()
        }
    }

    func reset() {
        switch profile {
        case .general:
            homeScore = 0
            awayScore = 0
            generalHistory.removeAll()
            saveGeneral()
        case .tennis:
            tennis = TennisMatchState()
            tennisHistory.removeAll()
            saveTennis()
        }
    }

    private func pushGeneralHistory() {
        generalHistory.append((homeScore, awayScore))
        if generalHistory.count > 50 {
            generalHistory.removeFirst(generalHistory.count - 50)
        }
    }

    private func pushTennisHistory() {
        tennisHistory.append(tennis)
        if tennisHistory.count > 80 {
            tennisHistory.removeFirst(tennisHistory.count - 80)
        }
    }

    private func saveGeneral() {
        defaults.set(homeScore, forKey: Keys.generalHome)
        defaults.set(awayScore, forKey: Keys.generalAway)
        let pairs = generalHistory.map { [$0.home, $0.away] }
        if let data = try? JSONEncoder().encode(pairs) {
            defaults.set(data, forKey: Keys.generalHistory)
        }
    }

    private func saveTennis() {
        if let data = try? JSONEncoder().encode(tennis) {
            defaults.set(data, forKey: Keys.tennisState)
        }
        let histData = try? JSONEncoder().encode(tennisHistory)
        defaults.set(histData, forKey: Keys.tennisHistory)
    }

    private func load() {
        migrateLegacyIfNeeded()

        if let raw = defaults.string(forKey: Keys.profile),
           let p = ScoreProfile(rawValue: raw) {
            profile = p
        }

        homeScore = defaults.integer(forKey: Keys.generalHome)
        awayScore = defaults.integer(forKey: Keys.generalAway)
        if let data = defaults.data(forKey: Keys.generalHistory),
           let pairs = try? JSONDecoder().decode([[Int]].self, from: data) {
            generalHistory = pairs.compactMap { pair in
                guard pair.count == 2 else { return nil }
                return (pair[0], pair[1])
            }
        }

        if let data = defaults.data(forKey: Keys.tennisState),
           let decoded = try? JSONDecoder().decode(TennisMatchState.self, from: data) {
            tennis = decoded
        }
        if let data = defaults.data(forKey: Keys.tennisHistory),
           let decoded = try? JSONDecoder().decode([TennisMatchState].self, from: data) {
            tennisHistory = decoded
        }

        keepWatchActiveWithWorkoutSession = defaults.bool(forKey: Keys.keepWorkoutSession)

        if let raw = defaults.string(forKey: Keys.inputMethod),
           let method = ScoreInputMethod(rawValue: raw) {
            inputMethod = method
        }

        debugDoubleTapMonitoring = defaults.bool(forKey: Keys.debugDoubleTapMonitoring)
    }

    private func migrateLegacyIfNeeded() {
        guard defaults.object(forKey: Keys.generalHome) == nil,
              defaults.object(forKey: Keys.legacyHome) != nil
        else {
            return
        }

        defaults.set(defaults.integer(forKey: Keys.legacyHome), forKey: Keys.generalHome)
        defaults.set(defaults.integer(forKey: Keys.legacyAway), forKey: Keys.generalAway)
        if let data = defaults.data(forKey: Keys.legacyHistory),
           let pairs = try? JSONDecoder().decode([[Int]].self, from: data) {
            defaults.set(data, forKey: Keys.generalHistory)
        }
        defaults.removeObject(forKey: Keys.legacyHome)
        defaults.removeObject(forKey: Keys.legacyAway)
        defaults.removeObject(forKey: Keys.legacyHistory)
    }
}
