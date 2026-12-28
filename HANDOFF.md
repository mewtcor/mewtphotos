# Mewt Photos · Opus 5.6 handoff

**Build 45 is on the iPhone. Everything planned for build 46, including Boreal Phase 4, is committed.** On 2026-12-28 the user approved the commit, push, iOS build 46 and the mewtMini server update. The [build log](docs/ios-builds.md) shows whether build 46 exists yet. The wider roadmap's Phase 08 remains open.

## Current state · 2026-12-28

- **Branch:** `mewt-photos-redesign`. Build 45 is `4c9f185`; the build 46 work is above it. [PR #1](https://github.com/mewtcor/mewtphotos/pull/1) to `main` is open.
- **Commits:** `a2dd9ae` Boreal app and tests, `7997bcb` docs, `d5288de` screen, recount and test fixes, `4c9f185` build 44 log row.
- **Checks:** CI run `52115395242` passed on `4c9f185`. iOS build 45 is run `52115597394`, attempt 3. The first two attempts failed because GitHub had no free Mac, not because of the code.
- **App file:** `MewtPhotos-b45.ipa` in `iCloudDrive\MewtPhotos` and `C:\sandbox\iloader\ipa`. SHA-256 `b153ecf43991844957bb630e5337155ac1cd6c632ad4ef5734f7524eb8f53283`.
- **Installed:** build 45, confirmed from the user's screenshots on 2026-12-28. Pairing was kept.
- **Uncommitted, on purpose:** `.claude/settings.json` and `.claude/hooks/`.

## Resume in place

1. Open `C:\codes\claude\photosync` on `mewt-photos-redesign`. Run `git status --short --branch`, `git log -2 --oneline` and `git diff --stat`. Read [.claude/CLAUDE.md](.claude/CLAUDE.md), [project state](.planning/STATE.md) and [Boreal v3](docs/boreal.md).
2. Boreal Phases 1–3 and the build 44 fixes are committed on this branch, above the separate server commit `b0a8327`. The local `.claude/settings.json` and `.claude/hooks/` changes are deliberately uncommitted; keep them separate. Do not reset, clean or reapply the original documentation patch.
3. Open `C:\codes\MewtPhotos-Handoff\mockup\index.html` for the simulated reference. The CSS and JavaScript stay outside the app. The app source is the source of truth for native behavior.

## Where to look

- **Phase 1** · [BackupPresentation](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupPresentation.swift) separates live state, current coverage, saved run totals and archive counts. Identifier matches alone cannot justify “All backed up”. An active transfer keeps Stop.
- **Phase 2** · [BackupTab](ios/MewtPhotos/UI/BackupTab.swift), [BorealFolder](ios/MewtPhotos/UI/BorealFolder.swift) and [the active shell](ios/MewtPhotos/UI/MewtPhotosRedesignView.swift) implement Boreal Day, Boreal Night and Obsidian. [AppModelUIAdapter](ios/MewtPhotos/AppModelUIAdapter.swift) bridges the app to SwiftUI. Keep telemetry separate from full library rebuilds.
- **Phase 3** · [LibraryView](ios/MewtPhotos/LibraryView.swift) owns local PhotoKit previews. [BackupHistory](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupHistory.swift) stores 20 events per pairing for five pairings, plus the last success, automatic attempt and three recent confirmations. History is separate from [RunRecord](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/RunRecord.swift). [BackupEngine](ios/MewtPhotos/BackupEngine.swift) records actual confirmations. [BackupRunner](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupRunner.swift) now samples completion time at finish. No server API change was needed for the UI.
- **Server distinction** · `b0a8327` checks stored asset IDs across pairings on one server. The iPhone scopes history and resumable work by canonical server URL and device ID. A new address or pairing gets separate history. Legacy schema-1 records decode without a destination and require a fresh current-server plan. Never infer a successful backup from an old record or an archive check.

## What changed after build 44

- **Wrong “Unavailable” label.** A plain photo that keeps a paired video, most likely a Live Photo with Live turned off, was marked Unavailable and blocked “All backed up”. `BackupPresentation.supports` now accepts it, and both parts are still checked. The two photos reported were confirmed on the server with their videos.
- **New “Check parts” status** (`.unconfirmed`). The item is on the server but the app cannot confirm every part. “Unavailable” now only means the last run skipped the item.
- **Recount timing.** `compareCoverage` reads the library again after the server answers. `Coverage.settling` counts again if photos were added or removed, up to three tries. If the library keeps changing, no coverage result is shown.
- **Backup screen.** Button Shapes no longer draws grey blobs, the speed graph stays hidden without a real speed, the list fades out behind the dock, and the end of a run says “Finishing…”.
- **Tests.** The pair-check tests now assert the `paired` flag. Removing the flag makes them fail.

## Waiting for the next iOS build

Committed after build 46 and not built yet. On 2026-12-28 the user approved the commit and push but chose to hold the build and include these in the next one. Starting it needs the user's go-ahead.

- The backup bar and percentage cover the whole backup, using the same count as "X of N originals sent". "This file N%" shows beside the speed.
- A labelled Stop button replaces the unlabelled square.
- Forget server asks first, and is off while a backup runs.
- Automatic backup says "On" instead of "Armed".
- The bell's red dot shows only for unread alerts, and that is remembered between launches (`SeenAlerts`).
- Library and Server text follows the iPhone's text size. `AdaptiveRow` stacks rows at accessibility sizes.

All 167 Swift tests passed, including the contract tests. A later fix to the "Backup stopped" alert key was only parsed. The app screens have not been compiled with Apple's SDK. No server change is needed.

## What changed after build 45 (for build 46)

- **Library.** [LibraryGrid](ios/MewtPhotos/UI/LibraryGrid.swift) adds a photo grid with a Grid/List switch. Tapping a photo opens its details.
- **Header.** [AppHeader](ios/MewtPhotos/UI/AppHeader.swift) is shown on all three tabs.
- **Server tab.** Connection and storage come first, then settings and diagnostics.
- **Motion.** New confirmations slide into the folder and the background glow drifts. Reduce Motion turns both off.
- **Vibration feedback.** `BackupHistory.feedback` allows it only for a manual start, stop or confirmed finish. The switch is under Theme on the Server tab and is on by default.
- **App switcher privacy.** [PrivacyCover](ios/MewtPhotos/UI/PrivacyCover.swift) hides every tab and sheet while the app is inactive. Only real backgrounding stops a run.
- **Status after a cold launch.** The app asks the server for its status before comparing. The library is shown first, so a slow server does not hold it back.
- **Same name and type.** The second original is sent as `NAME (2).ext`, only to a server that advertises `sameNamePairs`. *Needs the server update.*
- **Server count.** `/assets/count` leaves out pairs with a part missing on disk. *Needs the server update.*
- **Windows wording.** Server and web messages no longer assume Windows. *Needs the server update.*
- **One status for backed-up items.** `.matched` and `.verified` are now `.onServer`, shown as “On server”. The row details still say whether the last run sent the item. Run totals keep “Verified”, because they count what a run sent.
- **Library order.** With one status, new backups are no longer sorted below every older item.
- **Server tab.** The Theme menu and Export diagnostics log no longer use the default button style, which drew grey shapes with Button Shapes on.
- **Second original with the same filename.** `PhotoParts.companionName` gives the second file the extension of its real type, so both are sent. If the main file was stored by an earlier build, the late part is stored as `NAME (2).ext`. No real affected item has been identified.
- **Server storage.** The Server tab has a Storage card with archive size, free space and files stored.
- **Wording.** The remaining “matched” text on Backup and in its details now says “on server”.
- **Folder.** `BorealFolder` is 1.3 times larger, to follow the mockup.
- **Checks:** 162 Swift tests passed, including the contract tests against a temporary local server. 85 server tests and the type check passed, and all 20 app files passed a syntax check. No test covers the screens and Apple's SDK has not compiled them.
- **Test server warning:** set `MEWTPHOTOS_BACKUP_DIR` as well as `MEWTPHOTOS_DATA_DIR` for a temporary server. Without it, contract tests write into `Pictures\iPhone Backup`.

## Verification and limits

On 2026-12-28 in Ubuntu WSL with Swift 6.1.2, all **151 Swift tests** passed, including the contract tests against a temporary local server. All 79 server tests and the type check passed. Build 45 compiled with Apple's SDK. It gave three compiler warnings that build 44 also had: one actor-isolation warning on `AppModelUIAdapter` and two non-exhaustive `switch type` warnings. Tester reviewed the work before build 44. The fixes made after build 44 have had no independent review.

Not proven: the two photos wrongly marked Unavailable on build 44 have not been rechecked on the iPhone, and the recount timing fix was found by reading code, never reproduced on a device.

The [build log](docs/ios-builds.md) records builds and device results. Review [the device checklist](docs/iphone-test-checklist.md). Test thumbnail visibility after hide, delete, permission loss and foregrounding. Verify a stopped run with newly captured photos, retry after relaunch, automatic skips, changed pairing, and date/order of actual confirmations. Recent IDs flush on completion or stop and at most once every two seconds during bursts. A forced termination can lose the newest preview updates or leave a start-only event. A legacy recorded finish can reflect the older runner's start-time behavior.

### Known gaps, not fixed

- A photo added after a recount finishes shows only at the next recount: on reopening the app, tapping Recount or finishing a backup.
- “Originals sent” counts items, so a Live Photo counts once.
- Live Photos with identical videos, and other identical duplicates, may stay pending until another run.
- Until mewtMini is updated, items whose two originals share a name and type stay flagged, and the held count can include incomplete pairs.
- 26 files recorded by the server are missing on disk. They were lost on the Windows laptop before the move. 24 have a same-named photo in the archive, not proven identical. The other two have no copy found, and the user confirmed they are not on the iPhone or in Recently Deleted.

### Repeat the unit tests in the existing Ubuntu WSL session

The temporary Swift 6.1.2 toolchain was left in place for the handoff. It is outside the repository. If that directory is gone, use the project's normal Linux CI environment.

```bash
cd /mnt/c/codes/claude/photosync/ios/Packages/MewtPhotosCore
export S=/home/mewt/boreal-phase3.cItidE
export PATH="$S/usr/bin:$PATH" LD_LIBRARY_PATH="$S/usr/lib/x86_64-linux-gnu" SDKROOT="$S/sysroot"
export CPATH="$SDKROOT/usr/include/x86_64-linux-gnu:$SDKROOT/usr/include"
export LIBRARY_PATH="$SDKROOT/usr/lib/gcc/x86_64-linux-gnu/13:$SDKROOT/usr/lib/x86_64-linux-gnu"
find ../../MewtPhotos -name '*.swift' -print0 | xargs -0 swiftc -parse
swift test --scratch-path "$S/build" -Xlinker -rpath-link -Xlinker /usr/lib/x86_64-linux-gnu -Xlinker /usr/lib/x86_64-linux-gnu/libc.so.6 --skip Contract
```

## Next steps

1. **Install build 46** over build 45 with iloader. Do not delete the app first, because a fresh install needs pairing again.
2. **Confirm mewtMini runs the build 46 server code.** Its status should advertise `sameNamePairs`. Builds 45 and 46 are meant to work with either server version.
3. **Run the build 45 and 46 checks** in [the device checklist](docs/iphone-test-checklist.md) and record the result in [the build log](docs/ios-builds.md).

Committing, pushing and starting another iOS build each need the user's approval; the latest approval covered build 46 only. Start the manual macOS build only after [CI](.github/workflows/ci.yml) passes. If a build fails with “not acquired by Runner”, GitHub has no free Mac: rerun the same run later. Never test failure cases by damaging the real archive.

**App signing:** AltKeeper renewed build 45 on 2026-12-28 and its schedule is active again. That signing expires on 4 January 2027.

Phase 4 is implemented and needs device checks. Live Activities, signing changes, simulated pause and invented ETA are outside that phase.
