# Branching

## Branches

| Branch | Purpose |
|--------|---------|
| `main` | Production. Matches the latest App Store release. |
| `release/1.0` | Frozen line for v1.0 App Review / hotfixes only. Tag: `1.0.3`. |
| `develop` | Integration for the next release (v1.1+). Branch new work from here. |
| `feature/*` | Short-lived feature branches (merge → `develop`). |
| `archive/*` | Old experiments kept for reference, not shipped. |

## Workflow

**App in review (now)**  
- Do **not** change `release/1.0` unless Apple requests a hotfix build.  
- New features go on `feature/*` branched from `develop`.

**Starting a feature**
```bash
git checkout develop
git pull origin develop
git checkout -b feature/my-feature
# … work, commit …
git checkout develop
git merge feature/my-feature
git push origin develop
```

**Shipping a release**
1. Cut `release/x.y` from `develop` when ready to submit.  
2. Bump build number, archive **PonticoContainer**, upload.  
3. After App Store approval, merge `release/x.y` → `main` and tag.

**Hotfix during review**
```bash
git checkout release/1.0
# fix, bump build, upload
git checkout main && git merge release/1.0
git checkout develop && git merge release/1.0
```

## Remotes

- `origin` → https://github.com/MirLeo/Pontico (canonical)  
- `courtswipe` → legacy repo; do not push new work there.

## Archive

`archive/pre-pontico-double-hand-tap` — motion-based double-tap scoring on pre-Pontico `MatchPoint` naming. Port to Pontico on a new `feature/double-hand-tap` branch when ready.

## Smart Stack score card (`feature/live-activity`)

Pontico is watch-only, so **ActivityKit Live Activities cannot be started from the Watch** (Apple requires iOS to publish them). The equivalent for a standalone watch app is a **WidgetKit Smart Stack widget**:

- App Group: `group.com.mirleo.Pontico` (register in Developer portal for app + widget extension)
- Extension target: `PonticoWidgetExtension`
- Widget kind: `MatchScoreWidget`
- Score syncs on every point/undo/reset; marked active when the app backgrounds mid-match
- Tap opens Pontico via `pontico://score`

Register the App Group at [developer.apple.com/account](https://developer.apple.com/account) → Identifiers → App Groups before running on a physical device.

## Pair Mode (CloudKit) (`feature/pair-mode`)

Two watches (any two Apple IDs — not required to be the same iCloud family) sync points live via a CloudKit **public database**, keyed by a short join code:

- Container: `iCloud.com.mirleo.Pontico`
- Record types (public DB): `PairSession` (recordName = join code; fields `sport`, `status` where `status` is `waiting` / `active` / `active:N` / `ended`) and `PairEvent` (recordName `CODE-eN`; fields `sessionCode`, `scorer`, `kind`). Watches fetch by record ID — no query index required.
- Host taps **Start Paired Session** in Settings → gets a 4-digit code, waits; joiner taps **Join a Paired Session** and enters it
- Each watch only scores its own side (swipe up = "my point"); swipe down is disabled while paired since the partner's side is scored on their own watch. Swipe left (undo) and long-press (reset) act on both watches
- Long-press reset ends the paired session for both watches; there is no other way to leave a connected session by design
- Scores are derived by replaying the full ordered event log (`PairMatchEngine`) through the same tennis/padel/pickleball state machines used solo — this avoids race conditions if both watches score near-simultaneously at a game/set boundary
- Polls CloudKit every ~1.5s while a session is waiting/connected (no push notifications, no extra background modes needed)

**One-time manual setup (cannot be done from the CLI):**
1. Xcode → **Pontico** target → *Signing & Capabilities* → **+ Capability** → **iCloud** → check **CloudKit**, confirm container `iCloud.com.mirleo.Pontico` (create it if Xcode offers to)
2. [CloudKit Dashboard](https://icloud.developer.apple.com/dashboard/) → the container → **Development** environment → **Schema**:
   - Mark `PairEvent.sessionCode` (and `PairSession.sport`, `PairSession.status`) as **Queryable**
   - Under **Security Roles**, grant the **Authenticated (`_icloud`)** role **Read + Write + Create** on both `PairSession` and `PairEvent` — otherwise a joiner (different Apple ID than the host) can't read/write the host's session
   - Repeat/deploy the same schema to the **Production** environment before shipping
