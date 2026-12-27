# Mewt Photos · Opus 5.6 handoff

**Paused at the user's request after Boreal v3 Phase 3.** Phase 4 has not started. The Phase 1–3 review is done and its three findings are fixed. The next step is a native build and a device check. The wider roadmap's Phase 08 remains open.

## Resume in place

1. Open `C:\codes\claude\photosync` on `mewt-photos-redesign`. Run `git status --short --branch`, `git log -2 --oneline` and `git diff --stat`. Read [.claude/CLAUDE.md](.claude/CLAUDE.md), [project state](.planning/STATE.md) and [Boreal v3](docs/boreal.md).
2. Boreal Phases 1–3 are committed on this branch, above the separate server commit `b0a8327`. The local `.claude/settings.json` and `.claude/hooks/` changes are deliberately uncommitted; keep them separate. Do not reset, clean or reapply the original documentation patch.
3. Open `C:\codes\MewtPhotos-Handoff\mockup\index.html` for the simulated reference. The CSS and JavaScript stay outside the app. The app source is the source of truth for native behavior.

## Where to look

- **Phase 1** · [BackupPresentation](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupPresentation.swift) separates live state, current coverage, saved run totals and archive counts. Identifier matches alone cannot justify “All backed up”. An active transfer keeps Stop.
- **Phase 2** · [BackupTab](ios/MewtPhotos/UI/BackupTab.swift), [BorealFolder](ios/MewtPhotos/UI/BorealFolder.swift) and [the active shell](ios/MewtPhotos/UI/MewtPhotosRedesignView.swift) implement Boreal Day, Boreal Night and Obsidian. [AppModelUIAdapter](ios/MewtPhotos/AppModelUIAdapter.swift) bridges the app to SwiftUI. Keep telemetry separate from full library rebuilds.
- **Phase 3** · [LibraryView](ios/MewtPhotos/LibraryView.swift) owns local PhotoKit previews. [BackupHistory](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupHistory.swift) stores 20 events per pairing for five pairings, plus the last success, automatic attempt and three recent confirmations. History is separate from [RunRecord](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/RunRecord.swift). [BackupEngine](ios/MewtPhotos/BackupEngine.swift) records actual confirmations. [BackupRunner](ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupRunner.swift) now samples completion time at finish. No server API change was needed for the UI.
- **Server distinction** · `b0a8327` checks stored asset IDs across pairings on one server. The iPhone scopes history and resumable work by canonical server URL and device ID. A new address or pairing gets separate history. Legacy schema-1 records decode without a destination and require a fresh current-server plan. Never infer a successful backup from an old record or an archive check.

## Verification and limits

On 2026-12-28 in Ubuntu WSL with Swift 6.1.2, all **150 Swift tests** passed, including the 7 contract tests against a temporary local server. All 79 server tests and the type check passed. A separate QA review found no blocking defects. All iOS app sources passed `swiftc -parse`. Nine assertions on preview data ran with SwiftUI observation removed and a placeholder provider on Linux. All 11 Info.plist checks and Git whitespace checks passed. The temporary compiler setup is disposable. Known gaps from that review: a photo added while a recount is running can be missed until the next recount, no unit test asserts the `paired` flag on the pair check, and "originals sent" counts items, so a Live Photo counts once.

**When these changes were committed they had no Apple SDK type check, IPA, installation or iPhone result.** The [build log](docs/ios-builds.md) records any later build. Review [the device checklist](docs/iphone-test-checklist.md). Test thumbnail visibility after hide, delete, permission loss and foregrounding. Verify a stopped run with newly captured photos, retry after relaunch, automatic skips, changed pairing, and date/order of actual confirmations. Recent IDs flush on completion or stop and at most once every two seconds during bursts. A forced termination can lose the newest preview updates or leave a start-only event. A legacy recorded finish can reflect the older runner's start-time behavior.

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

## Next decision

When the user wants to resume, prioritize native validation. The [CI workflow](.github/workflows/ci.yml) covers syntax, server and contract checks. Start the manual macOS build only after CI passes. Follow [the install guide](docs/ios-install.md) and record actual build and device evidence in [the build log](docs/ios-builds.md). Never test failure cases by damaging the real archive.

Phase 4 is still pending. Its scope is moving prints, aurora motion, Reduce Motion, feedback and switcher privacy. Keep inactivity distinct from actual backgrounding. Live Activities, signing changes, simulated pause and invented ETA are outside that phase.
