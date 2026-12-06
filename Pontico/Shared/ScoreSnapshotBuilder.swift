import Foundation

enum ScoreSnapshotBuilder {
    static func make(from model: ScoreModel, isActive: Bool) -> MatchSnapshot {
        let profile = model.profile
        let homePrimary: String
        let awayPrimary: String
        let matchDetail: String

        switch profile {
        case .general:
            homePrimary = "\(model.homeScore)"
            awayPrimary = "\(model.awayScore)"
            matchDetail = "\(model.homeScore)–\(model.awayScore)"
        case .tennis:
            homePrimary = model.tennis.primaryLabel(isHome: true)
            awayPrimary = model.tennis.primaryLabel(isHome: false)
            matchDetail = tennisDetail(model.tennis)
        case .padel:
            homePrimary = model.padel.primaryLabel(isHome: true)
            awayPrimary = model.padel.primaryLabel(isHome: false)
            matchDetail = tennisDetail(model.padel)
        case .pickleball:
            homePrimary = model.pickleball.primaryLabel(isHome: true)
            awayPrimary = model.pickleball.primaryLabel(isHome: false)
            matchDetail = pickleballDetail(model.pickleball)
        }

        return MatchSnapshot(
            profile: profile.rawValue,
            sportTitle: profile.title,
            isActive: isActive && model.hasMatchInProgress,
            homePrimary: homePrimary,
            awayPrimary: awayPrimary,
            matchDetail: matchDetail,
            updatedAt: Date()
        )
    }

    private static func tennisDetail(_ state: TennisMatchState) -> String {
        if state.matchComplete {
            return "Final \(state.homeSets)–\(state.awaySets)"
        }
        if state.inTiebreak {
            return "TB \(state.homeSets)–\(state.awaySets)"
        }
        return "\(state.homeGames)–\(state.awayGames) · \(state.homeSets)–\(state.awaySets)"
    }

    private static func pickleballDetail(_ state: PickleballMatchState) -> String {
        if state.matchComplete {
            return "Final \(state.homeGames)–\(state.awayGames)"
        }
        return "\(state.homeGames)–\(state.awayGames)"
    }
}

extension ScoreModel {
    var hasMatchInProgress: Bool {
        switch profile {
        case .general:
            return homeScore > 0 || awayScore > 0
        case .tennis:
            return !tennis.isPristine
        case .padel:
            return !padel.isPristine
        case .pickleball:
            return !pickleball.isPristine
        }
    }

    func syncWidgetSnapshot(isActive: Bool? = nil) {
        let active = isActive ?? hasMatchInProgress
        SharedScoreStore.save(ScoreSnapshotBuilder.make(from: self, isActive: active))
    }

    func setWidgetMatchActive(_ active: Bool) {
        widgetMatchActive = active
        syncWidgetSnapshot(isActive: active)
    }

    private var widgetMatchActive: Bool {
        get {
            UserDefaults.standard.bool(forKey: "Pontico.widget.active")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "Pontico.widget.active")
        }
    }
}

private extension TennisMatchState {
    var isPristine: Bool {
        homePoints == 0 && awayPoints == 0 && homeGames == 0 && awayGames == 0
            && homeSets == 0 && awaySets == 0 && !inTiebreak
    }
}

private extension PickleballMatchState {
    var isPristine: Bool {
        homePoints == 0 && awayPoints == 0 && homeGames == 0 && awayGames == 0
    }
}
