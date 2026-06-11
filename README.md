# MatchPoint

Standalone Apple Watch scorekeeper: **blue** = home (top), **red** = away (bottom). Large white scores tuned for wrist visibility.

## Profiles (modes)

Open **Mode** from the **slider** button in the **bottom-right** corner of the scoreboard (over the away / lower half). Swipe **left** on the scoreboard is only for **undo**, not for changing screens.

| Profile | Behavior |
|--------|----------|
| **General** | Simple running totals (same as before). |
| **Tennis** | Point-by-point tennis: 0/15/30/40, deuce and advantage, games per set, **tiebreak at 6–6**, **best of three sets** (first to two sets). Same gestures; long-press reset clears the whole match. |

Each profile keeps its **own** score state and undo history. Your selected profile is remembered after relaunch.

## Gestures

| Gesture | Action |
|--------|--------|
| Swipe **up** | +1 home (blue) |
| Swipe **down** | +1 away (red) |
| Swipe **left** | Undo last score change |
| **Long press** | Reset (confirmation alert) |

## Features (phase 1)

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
