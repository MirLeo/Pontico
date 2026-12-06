# Pontico (App Store name: "Pontico: Score Keeper")

Standalone Apple Watch scorekeeper: **blue** = home (top), **red** = away (bottom). Large white scores tuned for wrist visibility.

<p align="center">
  <img src="docs/demo.gif" alt="Pontico demo: swiping to score, undo, and long-press to reset" width="320">
</p>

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

## Pair Mode

Sync a match between two Apple Watches over iCloud (CloudKit) — no iPhone or same-family account required.

1. On one watch, open **Settings → Pair Mode → Start Paired Session** and share the code shown.
2. On the other watch, open **Settings → Pair Mode → Join a Paired Session** and enter the code.
3. Each watch scores its own side by swiping up; swipe left undoes the last point from either watch; long-press to reset ends the session for both.

## Features

- Haptic feedback on score, undo, and reset
- Scores + undo history persisted across app relaunch (`UserDefaults`)
- Always-on display support (`UISupportsAlwaysOnDisplay`) and slightly dimmed styling when the watch is in low luminance (always-on)

## Open in Xcode

1. Double-click `Pontico.xcodeproj`
2. Select the **Pontico** scheme and your **Apple Watch** (or a watch simulator)
3. Set your **Team** under Signing & Capabilities if needed
4. Run (**⌘R**)

To archive for the App Store, use the **PonticoContainer** scheme (Any iOS Device). See `AppStoreListing.md`.

## Bundle ID & signing

- Watch app: `com.mirleo.Pontico.watchkitapp`
- iOS container (App Store record): `com.mirleo.Pontico`

Register both App IDs in the Apple Developer portal before uploading. Change the Team under Signing & Capabilities if needed.

## App icon

Add your Watch app icons in **Assets.xcassets → AppIcon** (1024×1024 marketing image is listed for completeness; Xcode may prompt for additional watch sizes when you archive).

## Does this need an iPhone app?

**No.** This is a standalone watchOS app (`WKWatchOnly` is set in the generated Info.plist). The iOS container target exists only so App Store Connect can accept the upload — nothing installs on iPhone. An iPhone companion is optional if you later want sync, remote control, or richer settings.
