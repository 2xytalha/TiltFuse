# Drop Rush — Game Center (Phase 2)

> Historical setup for the original app. For the existing app and version 1.3.0, follow [the current Apple setup guide](Apple-1.3.0-TR.md). Keep the registered App ID and existing leaderboards.

The application continues to play without Game Center. Signing in is optional.
An unsigned IPA cannot verify Game Center authentication or production ranking
access; a properly provisioned build and configured App Store Connect app are
required. No backend, API key or external SDK is included in the client.

## One-time Apple configuration

1. In Certificates, Identifiers & Profiles, register or select the **actual**
   Drop Rush App ID. Enable **Game Center** under its capabilities. The permanent project ID is
   `com.talhaates.droprush`. Register that exact ID in your Apple team
   (availability and registration must be confirmed there), select it in App Store Connect,
   and set the `APP_BUNDLE_ID` workflow variable to the same value. Do not reuse an ID from another app.
2. Create/select Drop Rush in App Store Connect and open its **Game Center**
   configuration. Create exactly these three leaderboards. These IDs are
   intentionally versioned to prevent silently mixing incompatible rules.

   | Display name (English) | Leaderboard ID | Type |
   | --- | --- | --- |
   | Endless Flow | `droprush.endless.v1` | Classic |
   | 2-Minute Blitz | `droprush.blitz.v1` | Classic |
   | Daily Seed | `droprush.daily.v1` | Recurring |

   For all three, select **Best Score**, **High to Low**, integer score format
   and no unnecessarily restrictive score range. For Daily Seed, start at
   **00:00 UTC**, duration **24 hours**, restart **every 24 hours** with no gap.
   Use UTC rather than local midnight: the daily seed uses this same boundary.
   Complete the required localized metadata (English, Turkish, Spanish,
   German, French, Japanese and Portuguese as supported by App Store Connect)
   and leaderboard review/release configuration.
3. With automatic signing (default), Xcode manages signing assets after you enable Game Center. Use a valid team App Store Connect API key with cloud-signing permissions. No P12 or downloaded profile is needed. The signed archive is checked for the Game Center entitlement. If selecting manual signing instead, regenerate the distribution profile after enabling Game Center, update `APPSTORE_PROFILE_BASE64`, and use its matching P12. The manual workflow verifies the exported IPA entitlement.
4. Build and test with the registered Bundle ID, Game Center-capable
   provisioning, and real test Game Center accounts on iPhone. The normal
   unsigned Debug/Release workflow is manual only. Pushes to main automatically
   run the TestFlight upload workflow after core verification.

Apple references:
- https://developer.apple.com/documentation/gamekit/gkleaderboard
- https://developer.apple.com/documentation/gamekit/gklocalplayer/authenticatehandler
- https://developer.apple.com/help/app-store-connect/configure-game-center/manage-leaderboards

## Client behavior

- Main menu → Leaderboards → select a mode, Global or Friends, and refresh.
  The view displays the top 25 returned entries, the player's rank in that scope,
  and the independent device record. No mock scores are used.
- Only completed positive-score rounds are submitted. No historical or
  abandoned scores are retroactively uploaded. A finished round that has no
  authenticated Game Center account stays local. A locally authenticated
  player who loses network access can retry queued submissions on foreground
  or refresh. The queue is persisted per player ID and leaderboard, retaining
  the highest pending result (bounded to 60 account/board records).
- Daily submissions target the loaded recurring occurrence, and are accepted
  by the client only if its start and duration match today's UTC seed.
  A run crossing UTC midnight retains its original local record but cannot
  submit into the next day's ranking. Expired pending daily results are
  discarded instead of being attributed to a different seed.
- Existing local records, saved Endless rounds, physics, audio, tutorial,
  bonus rules and game timers are unchanged. Game Center account setup errors
  never gate the play buttons. No score synchronization service or anti-cheat
  authority exists outside Apple Game Center; this is a client-side game.

## Device acceptance checks

- Play offline with Game Center signed out; finish each mode and verify local
  records persist. No staged login UI should interrupt a round.
- Sign in using the ranking menu. With two test accounts, finish different
  rounds and compare global and friends lists, own rank and descending scores.
- Restart or exit mid-round: no Game Center submission. Restore an Endless
  save and complete the round: submit once.
- With an authenticated account, disconnect networking before game over;
  reconnect, foreground/refresh and verify the pending score syncs. Switch
  accounts before reconnecting: the other account must not submit that score.
- Check UTC rollover; the new Daily Seed ranking must be empty or show only
  current-day results. An expired prior-day score must not enter the new day.
- Check seven app languages, long player names, empty/error states and
  accessibility text scaling.

A successful unsigned CI build verifies compilation and Swift core tests,
not the Apple-side configuration or the live network behavior.
