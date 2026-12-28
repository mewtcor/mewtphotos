# Mewt Photos for iPhone · Boreal v3

**Phase 4 is implemented for build 46, with device checks pending.** See the [Opus 5.6 handoff](../HANDOFF.md) before editing. Phases 1–3 are implemented and committed. Build 44 showed five screen issues on the iPhone; build 45 contains the fixes and is installed. The build 46 changes include Phase 4; see the handoff. The original documentation patch was based on `0b82e27`. Local server commit `b0a8327` recognizes assets across pairings. See the [build log](ios-builds.md) for installed versions.

## First change

[BackupPresentation](../ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupPresentation.swift) maps evidence to states, scoped counts and allowed actions. The SwiftUI view supplies wording, colours and icons. [Unit tests](../ios/Packages/MewtPhotosCore/Tests/MewtPhotosCoreTests/Unit/) cover the mapping and history.

Use the reference screen as the first test. While a new count runs, show **Checking library** with indeterminate progress. In Last run, keep 4,812 already on server, 77 verified, 0 failed and 0 unavailable. Their sum accounts for the previous 4,889 items. It cannot establish today's coverage. The server's 8,241 stored files include a different scope entirely.

The static screen keeps segmented coverage in Backup history. The implementation uses the existing transfer protocol and signing setup.

## How the screen gets its data

| Existing source | Use in the redesign |
| --- | --- |
| [MewtPhotosApp.swift](../ios/MewtPhotos/MewtPhotosApp.swift) | Mounts the active shell with one adapter and attaches the background scheduler. Keep that ownership and lifecycle. |
| [MewtPhotosRedesignView.swift](../ios/MewtPhotos/UI/MewtPhotosRedesignView.swift) | The shell mounts [BackupTab](../ios/MewtPhotos/UI/BackupTab.swift). Preserve the Library and Server tabs, alerts, scanner, diagnostics and log export. The older `ContentView` is not the app entry point. |
| [ObsidianTheme.swift](../ios/MewtPhotos/UI/ObsidianTheme.swift) | Extend the existing theme system. Keep the saved `mewt.ui.theme` and `mewt.ui.accent` values valid. |
| [MewtPhotosUIDataSource.swift](../ios/MewtPhotos/UI/MewtPhotosUIDataSource.swift) | Extend the protocol and `PreviewMewtDataSource` together. Keep demo controls and fabricated data in previews and tests. |
| [AppModelUIAdapter.swift](../ios/MewtPhotos/AppModelUIAdapter.swift) | Translate model state to the view. Preserve separate structural and telemetry updates. Never rebuild the full media list on each speed tick. |
| [BackupEngine.swift](../ios/MewtPhotos/BackupEngine.swift) and [Coverage.swift](../ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/Coverage.swift) | Recount compares the phone's library with held identifiers. Backup planning also handles paired resources. Reuse both paths. |
| [RunRecord.swift](../ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/RunRecord.swift) | A single saved run supports continuation and retry. A finished run can still contain failures or unavailable items. |

## Status rules

Keep operation, reachability, access, coverage freshness and previous results separate. An active transfer owns the main action until it stops. Surface any connection or access problem immediately without offering a second transfer.

| Evidence | Heading or message | Available action |
| --- | --- | --- |
| Unpaired | Pair a server | QR or manual pairing |
| Access undetermined, limited, denied or restricted | Explain the exact permission state | Request or explain full access. The existing planner requires it for recount and backup. |
| Server unreachable | Server offline | Preserve pending work. Open Server for connection checks. Pairing alone does not mean connected. |
| Recount running | Checking library | Show progress only when measurable. Keep the last run separate. |
| No current comparison or the last check failed | Coverage unknown or Couldn’t check library | Recount. Label any retained snapshot as stale. |
| Full access and an empty library | No photos or videos found | Refresh. Avoid a zero denominator. |
| Originals missing or a run stopped | Backup pending or Backup stopped | Back up starts or continues the run. Preserve the stop reason. |
| Transfer running | Backing up photos | Show current item, phase, speed and Stop. Show a batch fraction only when its meaning is known. |
| Failed or unavailable items | Backup needs attention | Retry failed items individually or together. Explain unavailable originals separately. |
| Fresh, complete evidence for every required original | All backed up | Show the scoped total, selected server and last successful backup time if known. |
| Archive verification running | Verifying archive | Show this as a separate server operation. Retain the library result. |

### Prevent false success

- The adapter now supplies `presentation`. Checking, failed and invalidated comparisons suppress current coverage. Changing the pairing or photo access invalidates earlier evidence.
- Current library counts come from one comparison. The server's held IDs can include assets from other pairings. Keep server-only IDs and archive file counts separate.
- [The API](api.md#incremental-check) returns primary identifiers from `/assets/held`. A held ID alone does not prove a Live Photo or RAW pair is complete. Require evidence for each required part before claiming complete protection. A recount therefore also sends held Live Photo and RAW pairs to `/assets/check` with `paired: true` when the server advertises `pairAssetCheck`, and counts a pair without its companion as missing. If only IDs are known, as with an older server, use “Library items matched” and retain the backup action.
- A plain photo can keep a paired video, for example a Live Photo with Live turned off. Treat it as a supported pair and check both parts. Show **Check parts** when an item is on the server but not every part can be confirmed. Reserve **Unavailable** for an item the last run skipped.
- The library can change while the server is answering. Recount reads the identifiers again afterwards and repeats the check if they differ, up to three tries. If the library keeps changing, show no coverage result.
- For a new upload, count a part only after `verified` or `duplicate`. A completed animation, sent byte count or finished run cannot substitute for confirmation. Unavailable iCloud originals, hidden-item limitations and excluded edits must remain visible where relevant.
- Keep **Recount library**, **Verify archive** and **Back up** distinct. Archive verification acceptance and its finish timestamp do not prove a successful backup. A stale or failed run must not advance the success time.

## Screen and interaction design

**Backup.** Show server name and connection state, appearance and alerts. Below the folder, give the current status the largest text. Follow with the scoped count, history link, one main action and an overflow menu. Keep Originals only visible. Preserve recount, QR pairing, archive verification, retries and the explanation that the phone keeps its originals.

**Files and storage.** Use a compact archive-size and free-space row that opens Server. Show items needing attention first. Provide thumbnail, filename, date, text status and expandable details. Keep Library search, filters and lazy resource inspection. Preserve Server pairing, automatic backup status, theme settings and diagnostics.

**Appearance.** Boreal Day is the default for new installs. Boreal Night and Obsidian remain selectable. The shell and sheets share the saved theme. Check contrast, large type and the bottom safe area in all appearances.

| Reference colours | Day | Night |
| --- | --- | --- |
| Background | `#E0EFFA` to `#F3F8FC` | `#122B48` to `#0B1627` |
| Text / secondary | `#102237` / `#51667D` | `#EFF7FF` / `#B4C5DF` |
| Links | `#1E63B0` | `#89C7FF` |
| Primary button | Mint with dark text | Mint with dark text |

**Living folder.** The static folder uses up to three recent confirmed transfers, newest in the centre, with illustrated placeholders. Completion order comes from server acknowledgements. The Library list remains sorted for triage. Moving prints and the animated glow are implemented for build 46, with device checks pending.

**Thumbnail boundary.** [LibraryView.swift](../ios/MewtPhotos/LibraryView.swift) provides local-only PhotoKit previews. Visible rows cancel requests on disappearance. The in-memory cache uses limits of 72 images and 20 MiB. Photo library changes, foreground refresh, server switches and permission changes invalidate previews. Hidden or inaccessible assets use placeholders. Uploads still use original resources.

**Motion and feedback.** Drift a low-contrast ice-blue, mint and lavender glow behind the folder. The reference uses a slow 15-second cycle with faster movement during transfers. Respect Reduce Motion, stop offscreen work and show equivalent text without animation. Use optional feedback on start, stop and confirmed completion. Suppress duplicate events on view re-entry.

## What the prototype simulates

| Feature | Native implementation decision |
| --- | --- |
| Transfer speed and ETA | Reuse `transferSpeedMBps` and `speedSamples`. A file fraction is not a run fraction. Omit ETA until total remaining bytes and a stable aggregate rate are available. Never count retransmitted bytes twice. |
| Pause and resume | The existing controls are Stop and Back up to continue. Retain those labels and behaviour until pause semantics exist and pass interruption tests. |
| Timeline | [BackupHistory](../ios/Packages/MewtPhotosCore/Sources/MewtPhotosCore/BackupHistory.swift) keeps 20 events for each of five pairings, the latest successful backup, automatic attempt and three recent confirmations. The timeline distinguishes a recount, a confirmed backup, a stopped run and an unconfirmed finish. The separate resumable record retains its original schema with an optional destination. |
| Privacy | Obscure thumbnails, details and filenames before switcher capture. Restore on activation. A privacy overlay during inactivity must not invoke the engine's background-stop path. |
| Dynamic Island and lock screen | Keep a compact in-app indicator for now. The current [project](../ios/project.yml) has one application target. CI rejects extensions and entitlements. Assess ActivityKit, packaging and the AltStore installation path separately. Preserve those checks. |
| Background activity | `onEnteredBackground()` stops a foreground run. [BackgroundSyncScheduler](../ios/MewtPhotos/BackgroundSyncScheduler.swift) schedules separate opportunistic work. “Armed” does not mean a transfer is running or will run at a particular time. |

## Delivery and testing

Phases 1–4 below describe implemented scope with device checks pending. Phase 5 remains ahead.

1. **Status model and previews.** Test stale success after a failed refresh, limited access, an empty library, server-only items, a missing companion, unavailable items and a finished run with failures. Cover the 4,889-item example above.
2. **Static Backup screen.** Wire the adapter and preview fixtures. Verify both themes, existing settings, VoiceOver labels, large text and every existing action. Keep the engine and API unchanged.
3. **History and thumbnails.** Add completion timestamps and a bounded thumbnail cache. Verify retry, interruption, server changes and app relaunch. Keep the existing run record readable.
4. **Motion and privacy.** Add sliding prints, aurora, feedback and switcher protection. Test on the phone with a large library. Keep system activities a separate feasibility decision.
5. **Build deliberately.** Follow the [install guide](ios-install.md) and [device checklist](iphone-test-checklist.md). Run the normal Windows and Linux CI checks first. Batch related UI work into a manual iOS build, then record its actual number, commit and device result in the [build log](ios-builds.md).

The browser mockup is a visual reference. Its sample picker, state buttons, timers, simulated scan and Reset demo belong outside the shipping app.
