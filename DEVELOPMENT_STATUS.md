# DropRush! 1.3.0

Development branch `release/1.3.0` • Bundle `com.talhaates.droprush` • iOS 17+ • iPhone and iPad

Use [branch history](https://github.com/2xytalha/TiltFuse/commits/release/1.3.0) for the current SHA and [progression checks](https://github.com/2xytalha/TiltFuse/actions/workflows/progression-checks.yml) for per-commit evidence. Pushing main uploads to TestFlight. Keep development here until Apple configuration and release checks are complete. No intermediate uploads or unsigned packages.

## Recovered work

- Base `f537d59` on main and release/drop-rush-1.3.0. Verification branch workflow `157a48b` runs Swift 6 core checks and the iOS type checker without signing.
- Phase 1 commit `27ab536` added round rewards, the record HUD, reminder timing, earlier fly-bys and faster new rounds. Preserve the original 20-second clock on v1.0 Endless saves.
- Run 51194108316 failed at DifficultyProfile.swift due to Swift memberwise argument order. Fixed in `b1e453d`. macOS run [51295980113](https://github.com/2xytalha/TiltFuse/actions/runs/51295980113) passed 65 Swift checks and strict iOS type checking. Endless replays also receive an opening power after the once-daily star.

## Next work

The branch now checks the real Release target and its bundled assets without signing, archiving, exporting or distributing. The identity and required-reason checks passed locally. The source entitlements now specify Game Center and `iCloud.com.talhaates.droprush` with CloudKit. The distribution export requests Production. Neither the signed profile nor the remote schema has been verified.

Next checkpoint is collection migration, star spending, mission tiers and the four equipment categories. Career, Daily Seed social features, weekly rotation, CloudKit and local statistics are in development. Confirm Game Center achievements, weekly recurring leaderboard, iCloud container, schema and signing. Physical iPhone/iPad sessions and Apple account configuration have not been verified.

## Phase 2 · Collection checkpoint

The preceding release configuration `06befbf` passed Swift, iOS type checks and the unexported iPhone/iPad Release build in [51297593446](https://github.com/2xytalha/TiltFuse/actions/runs/51297593446). No signing or upload was attempted.

- The original collection key stays intact. New progress stores UTC reward receipts, earned and available stars, permanent purchases, best streak and four equipped cosmetics. Merge receipts by union and use the maximum for legacy balances. Keep equipment choices local.
- Three tiers of missions grant 1, 2 and 3 stars. Attendance and completion each grant one more. The optional pickup and one-time streak bonus are separate. The week rotation defines reward names for the collection. Event play follows in the next checkpoint.
- A real personal improvement, mission, collected star or completed Daily Seed can prompt for reminders. A first incidental score alone cannot. Live celebration never captures input.
- Run the new migration, mission, streak and purchase checks. Next wire career, Game Center and weekly play. iCloud production schema, Apple metadata and device testing are outstanding.

## Phase 3 · Career and social features

- Phase 2 commit `f4173a0` passed all 70 checks, Swift 6 iOS type checking and the iPhone/iPad Release build in [51298013738](https://github.com/2xytalha/TiltFuse/actions/runs/51298013738).
- Added career progression and 25 Game Center achievements. Accumulate counters by installation and mode, de-duplicate completed rounds and preserve the pending career tally in Endless saves. Daily invitations only accept the current dated ruleset. Friends, yesterday's global standings and sharing use the existing Daily Seed.
- Weekly Game Center scoring needs a captured week, so this checkpoint includes the six event rules, UTC rollover tests and guarded score submission. The profile includes the private on-device statistics page. A separate macOS job generates the Apple artwork and catalog without uploading to Apple.
- Next verify this commit, finish private CloudKit sync and conflict tests, update release guidance, verify simulator behavior, and review Apple account requirements.
