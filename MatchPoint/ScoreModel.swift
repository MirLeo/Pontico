import Combine
import Foundation

final class ScoreModel: ObservableObject {
    @Published private(set) var profile: ScoreProfile = .general

    @Published private(set) var inputMethod: ScoreInputMethod = .swipe

    /// Live double-tap diagnostics overlay + console logging (see hidden developer options).
    @Published private(set) var debugDoubleTapMonitoring = false

    /// Unlocked via a hidden gesture in Settings — reveals double-tap input + debug overlay options.
    @Published private(set) var developerModeUnlocked = false

    @Published private(set) var hasSeenOnboarding = false
    @Published var onboardingReplayRequested = false

    @Published private(set) var hasSeenWorkoutTip = false
    @Published var workoutTipReplayRequested = false

    @Published private(set) var homeScore: Int = 0
    @Published private(set) var awayScore: Int = 0

    @Published private(set) var tennis = TennisMatchState()
    @Published private(set) var padel = TennisMatchState()
    @Published private(set) var pickleball = PickleballMatchState()

    private var generalHistory: [(home: Int, away: Int)] = []
    private var tennisHistory: [TennisMatchState] = []
    private var padelHistory: [TennisMatchState] = []
    private var pickleballHistory: [PickleballMatchState] = []

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let profile = "MatchPoint.profile"
        static let inputMethod = "MatchPoint.inputMethod"
        static let debugDoubleTapMonitoring = "MatchPoint.debugDoubleTapMonitoring"
        static let developerModeUnlocked = "MatchPoint.developerModeUnlocked"
        static let hasSeenOnboarding = "MatchPoint.hasSeenOnboarding"
        static let hasSeenWorkoutTip = "MatchPoint.hasSeenWorkoutTip"
        static let generalHome = "MatchPoint.general.home"
        static let generalAway = "MatchPoint.general.away"
        static let generalHistory = "MatchPoint.general.history"
        static let tennisState = "MatchPoint.tennis.state"
        static let tennisHistory = "MatchPoint.tennis.history"
        static let padelState = "MatchPoint.padel.state"
        static let padelHistory = "MatchPoint.padel.history"
        static let pickleballState = "MatchPoint.pickleball.state"
        static let pickleballHistory = "MatchPoint.pickleball.history"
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
        case .padel: return !padelHistory.isEmpty
        case .pickleball: return !pickleballHistory.isEmpty
        }
    }

    func setProfile(_ newProfile: ScoreProfile) {
        profile = newProfile
        defaults.set(newProfile.rawValue, forKey: Keys.profile)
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

    /// Only honor the (hidden) double-tap input method while developer mode is actually unlocked —
    /// guards against a stale `inputMethod`/`debugDoubleTapMonitoring` value left over from testing
    /// silently disabling swipe-up (double-tap and swipe-up both score "home", so they're mutually exclusive).
    var effectiveInputMethod: ScoreInputMethod {
        developerModeUnlocked ? inputMethod : .swipe
    }

    var effectiveDebugDoubleTapMonitoring: Bool {
        developerModeUnlocked && debugDoubleTapMonitoring
    }

    func setDeveloperModeUnlocked(_ enabled: Bool) {
        guard enabled != developerModeUnlocked else { return }
        developerModeUnlocked = enabled
        defaults.set(enabled, forKey: Keys.developerModeUnlocked)
        if !enabled {
            setInputMethod(.swipe)
            setDebugDoubleTapMonitoring(false)
        }
    }

    func completeOnboarding() {
        guard !hasSeenOnboarding else { return }
        hasSeenOnboarding = true
        defaults.set(true, forKey: Keys.hasSeenOnboarding)
    }

    func requestOnboardingReplay() {
        onboardingReplayRequested = true
    }

    func completeWorkoutTip() {
        guard !hasSeenWorkoutTip else { return }
        hasSeenWorkoutTip = true
        defaults.set(true, forKey: Keys.hasSeenWorkoutTip)
    }

    func requestWorkoutTipReplay() {
        workoutTipReplayRequested = true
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
        case .padel:
            guard !padel.matchComplete else { return }
            pushPadelHistory()
            var next = padel
            next.addPoint(isHome: true)
            padel = next
            savePadel()
        case .pickleball:
            guard !pickleball.matchComplete else { return }
            pushPickleballHistory()
            var next = pickleball
            next.addPoint(isHome: true)
            pickleball = next
            savePickleball()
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
        case .padel:
            guard !padel.matchComplete else { return }
            pushPadelHistory()
            var next = padel
            next.addPoint(isHome: false)
            padel = next
            savePadel()
        case .pickleball:
            guard !pickleball.matchComplete else { return }
            pushPickleballHistory()
            var next = pickleball
            next.addPoint(isHome: false)
            pickleball = next
            savePickleball()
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
        case .padel:
            guard let last = padelHistory.popLast() else { return }
            padel = last
            savePadel()
        case .pickleball:
            guard let last = pickleballHistory.popLast() else { return }
            pickleball = last
            savePickleball()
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
        case .padel:
            padel = TennisMatchState()
            padelHistory.removeAll()
            savePadel()
        case .pickleball:
            pickleball = PickleballMatchState()
            pickleballHistory.removeAll()
            savePickleball()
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

    private func pushPadelHistory() {
        padelHistory.append(padel)
        if padelHistory.count > 80 {
            padelHistory.removeFirst(padelHistory.count - 80)
        }
    }

    private func pushPickleballHistory() {
        pickleballHistory.append(pickleball)
        if pickleballHistory.count > 80 {
            pickleballHistory.removeFirst(pickleballHistory.count - 80)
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

    private func savePadel() {
        if let data = try? JSONEncoder().encode(padel) {
            defaults.set(data, forKey: Keys.padelState)
        }
        let histData = try? JSONEncoder().encode(padelHistory)
        defaults.set(histData, forKey: Keys.padelHistory)
    }

    private func savePickleball() {
        if let data = try? JSONEncoder().encode(pickleball) {
            defaults.set(data, forKey: Keys.pickleballState)
        }
        let histData = try? JSONEncoder().encode(pickleballHistory)
        defaults.set(histData, forKey: Keys.pickleballHistory)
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

        if let data = defaults.data(forKey: Keys.padelState),
           let decoded = try? JSONDecoder().decode(TennisMatchState.self, from: data) {
            padel = decoded
        }
        if let data = defaults.data(forKey: Keys.padelHistory),
           let decoded = try? JSONDecoder().decode([TennisMatchState].self, from: data) {
            padelHistory = decoded
        }

        if let data = defaults.data(forKey: Keys.pickleballState),
           let decoded = try? JSONDecoder().decode(PickleballMatchState.self, from: data) {
            pickleball = decoded
        }
        if let data = defaults.data(forKey: Keys.pickleballHistory),
           let decoded = try? JSONDecoder().decode([PickleballMatchState].self, from: data) {
            pickleballHistory = decoded
        }

        if let raw = defaults.string(forKey: Keys.inputMethod),
           let method = ScoreInputMethod(rawValue: raw) {
            inputMethod = method
        }

        debugDoubleTapMonitoring = defaults.bool(forKey: Keys.debugDoubleTapMonitoring)
        developerModeUnlocked = defaults.bool(forKey: Keys.developerModeUnlocked)
        hasSeenOnboarding = defaults.bool(forKey: Keys.hasSeenOnboarding)
        hasSeenWorkoutTip = defaults.bool(forKey: Keys.hasSeenWorkoutTip)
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
