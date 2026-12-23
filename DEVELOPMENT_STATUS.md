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
