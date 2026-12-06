import Foundation

/// Derives paired-session scoreboard state by replaying its ordered event log through the exact
/// same per-sport state machines used solo, so tennis/padel/pickleball rules (deuce, sets,
/// tiebreak) stay perfectly consistent on both watches no matter which one is "ahead" on syncing.
///
/// Replay is always done from the full event log rather than incremental local mutation — this
/// sidesteps ordering races entirely (e.g. both watches scoring near-simultaneously right at a
/// game point) since every device recomputes the same deterministic result from the same
/// server-ordered list.
struct PairMatchEngine {
    let profile: ScoreProfile
    private(set) var generalHome = 0
    private(set) var generalAway = 0
    private(set) var tennis = TennisMatchState()
    private(set) var padel = TennisMatchState()
    private(set) var pickleball = PickleballMatchState()

    /// Set once a `.reset` event is encountered during replay — signals the session is over.
    private(set) var endedByReset = false

    var matchComplete: Bool {
        switch profile {
        case .general: return false
        case .tennis: return tennis.matchComplete
        case .padel: return padel.matchComplete
        case .pickleball: return pickleball.matchComplete
        }
    }

    init(profile: ScoreProfile) {
        self.profile = profile
    }

    /// Rebuilds derived state from scratch. `myRole` decides which side is "home" (You) versus
    /// "away" on *this* device — the same underlying event can be a home point on one watch and
    /// an away point on the other.
    static func replay(profile: ScoreProfile, events: [PairEvent], myRole: PairRole) -> PairMatchEngine {
        var engine = PairMatchEngine(profile: profile)

        // Undo cancels the most recent surviving point, regardless of who scored it — collapse
        // point/undo pairs first so we only ever feed real points into the state machines below.
        var effectivePoints: [PairEvent] = []
        for event in events {
            switch event.kind {
            case .point:
                effectivePoints.append(event)
            case .undo:
                _ = effectivePoints.popLast()
            case .reset:
                engine.endedByReset = true
            }
            if engine.endedByReset { break }
        }

        for point in effectivePoints {
            engine.addPoint(isHome: point.scorer == myRole)
        }
        return engine
    }

    private mutating func addPoint(isHome: Bool) {
        switch profile {
        case .general:
            if isHome { generalHome += 1 } else { generalAway += 1 }
        case .tennis:
            guard !tennis.matchComplete else { return }
            tennis.addPoint(isHome: isHome)
        case .padel:
            guard !padel.matchComplete else { return }
            padel.addPoint(isHome: isHome)
        case .pickleball:
            guard !pickleball.matchComplete else { return }
            pickleball.addPoint(isHome: isHome)
        }
    }
}
