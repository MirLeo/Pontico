---
title: Privacy Policy
permalink: /privacy/
---

# Pontico: Score Keeper — Privacy Policy

_Last updated: November 16, 2026_

Pontico: Score Keeper ("Pontico") does not collect, store, or sell any personal data for advertising, analytics, or tracking. No analytics, advertising, or tracking SDKs are included, and we never track you across other companies' apps or websites.

## Solo scoring

By default, Pontico works entirely offline:

- No account or sign-in is required to score a match by yourself.
- Scores, match history, and settings are stored only locally on your Apple Watch, using standard on-device storage (`UserDefaults`), and are never transmitted off the device.
- No network requests are made for solo scoring.

## Pair Mode (optional)

Pair Mode lets two Apple Watches sync a live match over Apple's CloudKit service. It only runs if you choose to start or join a paired session, and it requires your watch to be signed into iCloud.

While a paired session is active, the following is sent to Apple CloudKit (Pontico's private app database, not shared with us as a company beyond standard Apple iCloud infrastructure):

- The 4-digit join code, chosen sport, and session status.
- A log of score, undo, and reset events, tagged only as "host" or "joiner" — not your name.
- Your iCloud account identity, which CloudKit uses to authorize reading and writing that session's records. We do not see your name, email, or Apple ID directly; CloudKit associates records with your iCloud account on Apple's servers.

We do not add our own servers, analytics, or advertising to this sync — it is Apple's CloudKit infrastructure end to end. Session records are deleted when a paired match ends (best effort); if a session is abandoned without being properly ended, its records may persist in CloudKit until removed.

## Purchases

Pontico offers an optional one-time in-app purchase to unlock unlimited Pair Mode hosting. Purchases are processed entirely by Apple through StoreKit — we do not receive or store your payment details.

## What we don't do

- No HealthKit, location, contacts, or photo access.
- No third-party analytics, advertising, or tracking SDKs.
- No data is sold or shared for advertising.

If this policy changes in the future, this page will be updated and the date above revised.

Questions about this policy can be sent to [mirazimisaeed@gmail.com](mailto:mirazimisaeed@gmail.com).
