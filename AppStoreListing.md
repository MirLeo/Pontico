# App Store Connect listing copy

Draft copy for the "Pontico: Score Keeper" listing. Paste directly into the corresponding
App Store Connect fields. Character counts are noted so you can sanity-check after any edits —
Apple enforces hard limits on Name/Subtitle/Keywords.

## Name (30 char max)

```
Pontico: Score Keeper
```
22 characters.

## Subtitle (30 char max)

```
Tennis, Padel & Pickleball
```
26 characters.

## Promotional text (170 char max, editable anytime without a new build)

```
Swipe up to score, down for your opponent, left to undo, hold to reset. Tennis, padel, and pickleball, right on your wrist.
```
125 characters.

## Keywords (100 char max, comma-separated, no spaces after commas)

```
scoreboard,tracker,rally,racquet,wrist,undo,sports,match,counter,points,sets,games,court,swipe
```
94 characters. (Deliberately avoids repeating words already in Name/Subtitle — "score," "keeper," "tennis," "padel," "pickleball" are already indexed for free.)

## Description (4000 char max, not indexed for search but drives conversion)

```
Pontico turns your Apple Watch into a courtside scoreboard — no phone, no clipboard, no losing track mid-rally.

Built for players who want the score on their wrist and nothing else. One swipe scores a point, no digging through menus mid-match.

FOUR WAYS TO PLAY
• General — simple point-by-point tally for any two-sided game
• Tennis — full scoring: 0/15/30/40, deuce and advantage, games, tiebreaks at 6–6, best of three sets
• Padel — the same trusted tennis scoring, sized for the padel court
• Pickleball — rally scoring to 11, win by 2, best of three games

SCORE WITHOUT LOOKING TWICE
• Swipe up — point for you
• Swipe down — point for your opponent
• Swipe left — undo the last point
• Hold — reset the match (with a confirmation, so you don't lose a close one by accident)

Every swipe is confirmed with haptic feedback, so you can keep your eyes on the game.

BUILT FOR THE COURT, NOT THE COUCH
• Always-on display support — check the score without raising your wrist
• Each sport remembers its own running score and undo history, even after you close the app
• A short first-launch tutorial shows you every gesture before your first match

PRIVACY, KEPT SIMPLE
Pontico doesn't ask for an account and doesn't need your health data. Solo scoring stays on your watch. Pair Mode is optional: when you choose it, two watches sync a live match through your iCloud account using Apple's CloudKit, and nothing is sent to any third party or advertiser.

Whether it's a friendly tennis set, a padel match with friends, or a fast pickleball rally, Pontico keeps the score so you don't have to.
```

## In-App Purchase

Create one **non-consumable** product in App Store Connect before the next upload, with this exact ID:

```
com.mirleo.Pontico.pairUnlock
```

- Reference name: **Pair Mode**
- Type: Non-Consumable
- Suggested price: **$4.99** (change anytime in App Store Connect)
- Description: Start unlimited paired matches from this watch. Join stays free.

The app gives **3 free hosted matches** (counted only when the other watch joins), then requires this unlock. Join is always free. Sandbox testing uses `Pontico/Pairing/Pontico.storekit` on the Pontico scheme.

## What's New (leave blank for the very first submission — only needed on updates)

Pair Mode: sync a live match between two watches with a 4-digit code. Host a paired match on one watch, join from the other, and both watches show the same score.

Smart Stack widget: keep the current score one glance away on your watch face.

Pair Mode includes 3 free hosted matches. After that, a one-time unlock starts unlimited paired matches. Joining is always free.

## Support URL & Privacy Policy URL

Both required fields — the content lives in [`SUPPORT.md`](./SUPPORT.md) and
[`PRIVACY.md`](./PRIVACY.md) at the repo root so it's version-controlled alongside the app.
Once the repo is on GitHub, point App Store Connect at one of:

**Fastest (works the moment the repo is public), no setup:**
```
https://github.com/MirLeo/Pontico/blob/main/SUPPORT.md
https://github.com/MirLeo/Pontico/blob/main/PRIVACY.md
```

**Cleaner presentation (GitHub Pages) — already set up in this repo:**
`PRIVACY.md`/`SUPPORT.md` have Jekyll front matter with clean permalinks, and `_config.yml`
sets the Cayman theme and excludes the Xcode project from the build. Just flip the switch:
1. Go to the repo's **Settings → Pages**.
2. Under "Build and deployment", set **Source: Deploy from a branch**, branch **main**, folder **/ (root)**.
3. Save — GitHub builds the Jekyll site automatically (a couple minutes the first time).
4. Your pages land at:
   ```
   https://mirleo.github.io/Pontico/support/
   https://mirleo.github.io/Pontico/privacy/
   ```

Both files now use `mirazimisaeed@gmail.com` and a real "last updated" date — no placeholders left.

## App Privacy questionnaire (App Store Connect "App Privacy" section)

Pair Mode syncs match events through CloudKit, and the Pair Mode unlock is an in-app purchase.
Answer **Yes** to "Do you or your third-party partners collect data from this app?" and declare:

- **Identifiers → User ID** (iCloud account used by CloudKit) — Linked, not used for tracking, App Functionality
- **Other Data → Gameplay Content** (join code, sport, score/undo/reset events) — Linked, not used for tracking, App Functionality
- **Purchases** (one-time Pair Mode unlock) — Linked, not used for tracking, App Functionality

Do **not** claim "Data Not Collected". Solo scoring still stays on-device; see `PRIVACY.md`.

## Archiving for the App Store

App Store Connect has no standalone "watchOS" platform — every listing is technically an iOS
record, and a watch-only app must ship as a minimal iOS "container" with the real watch app
embedded inside it. This project has **two schemes**:

- **`Pontico`** — the watch app itself. Use this for day-to-day development: build/run
  directly to a Watch simulator or paired Watch.
- **`PonticoContainer`** — the iOS container that embeds the built `Pontico.app` under `Watch/`.
  **This is the one to Archive and upload for App Store submission.** It never runs on a real
  iPhone (`LSApplicationLaunchProhibited` is set) — it exists purely so Xcode/App Store Connect
  have an iOS bundle to package and distribute.

The container carries the public bundle ID (`com.mirleo.Pontico`, registered as an App ID in
the Developer portal); the watch app itself now carries the nested `com.mirleo.Pontico.watchkitapp`
identifier, which also needs registering as its own explicit App ID before Xcode can generate a
distribution provisioning profile for it.

To archive: select the **PonticoContainer** scheme, destination **Any iOS Device**, then
**Product → Archive**, then **Distribute App → App Store Connect → Upload** from the Organizer.

## Category

- Primary: **Sports**
- Secondary (optional): **Health & Fitness**

## Age Rating

No objectionable content, no user-generated content, no gambling — should qualify for the
lowest tier (4+) once you complete the standard questionnaire in App Store Connect.

---

Notes:
- `SUPPORT.md`/`PRIVACY.md` already use the real contact email and date — no placeholders left.
- Support URL and Privacy Policy URL must be live, publicly reachable pages — App Store
  Connect will reject the listing at submission if either 404s.
