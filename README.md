# MatchPoint (App Store name: "CourtSwipe: Score Keeper")

Standalone Apple Watch scorekeeper: **blue** = home (top), **red** = away (bottom). Large white scores tuned for wrist visibility.

<p align="center">
  <img src="docs/demo.gif" alt="CourtSwipe demo: swiping to score, undo, and long-press to reset" width="320">
</p>

> The Xcode project, scheme, and bundle ID keep the internal name `MatchPoint` — only the user-visible Watch app name (`CFBundleDisplayName`) and App Store listing use the public brand **CourtSwipe: Score Keeper**, chosen to avoid collision with several existing "MatchPoint" score-keeping apps and to match how people actually search (sport name + "score keeper"/"scoreboard").

## Sports (profiles)

Open **Settings** from the **slider** button in the **bottom-right** corner of the scoreboard.

| Profile | Behavior |
|--------|----------|
| **General** | Simple running totals. |
| **Tennis** | Point-by-point: 0/15/30/40, deuce/advantage, games per set, tiebreak at 6–6, best of three sets. |
| **Padel** | Same scoring as Tennis. |
| **Pickleball** | Rally scoring to 11 (win by 2), best of three games. |

Each profile keeps its **own** score state and undo history, and is remembered after relaunch.

## Gestures

| Gesture | Action |
|--------|--------|
| Swipe **up** | +1 home (blue) |
| Swipe **down** | +1 away (red) |
| Swipe **left** | Undo last score change |
| **Long press** | Reset (confirmation alert) |

A short onboarding tutorial walks through these gestures on first launch, and can be replayed anytime from Settings.

## Features

- Haptic feedback on score, undo, and reset
- Scores + undo history persisted across app relaunch (`UserDefaults`)
- Always-on display support (`UISupportsAlwaysOnDisplay`) and slightly dimmed styling when the watch is in low luminance (always-on)

## Open in Xcode

1. Double-click `MatchPoint.xcodeproj`
2. Select the **MatchPoint** scheme and your **Apple Watch** (or a watch simulator)
3. Set your **Team** under Signing & Capabilities if needed
4. Run (**⌘R**)

## Bundle ID & signing

Default bundle identifier: `com.mirleo.MatchPoint`. Change it in the target’s **General** tab if you publish.

## App icon

Add your Watch app icons in **Assets.xcassets → AppIcon** (1024×1024 marketing image is listed for completeness; Xcode may prompt for additional watch sizes when you archive).

## Does this need an iPhone app?

**No.** This is a standalone watchOS app (`WKWatchOnly` is set in the generated Info.plist). An iPhone companion is optional if you later want sync, remote control, or richer settings.

## Developer-only features

Motion-based double-tap scoring (heuristic + Core ML) exists in the codebase but is hidden from the shipping UI for the swipe-only v1. To reveal it on-device: open Settings and tap the "CourtSwipe" footer text 5 times to toggle developer mode, which reveals the input-method picker and double-tap debug overlay.
