---
gsd_state_version: "1.0"
current_phase: 08
current_phase_name: Interface Redesign
status: in progress
stopped_at: Boreal v3 Phases 1-3 reviewed and committed. Native build and device checks pending. Phase 4 has not started.
last_updated: "2026-12-28"
last_activity: 2026-12-28
last_activity_desc: Fixed three Boreal review findings. All 150 Swift tests, including the contract suite, and 79 server tests passed.
progress:
  total_phases: 8
  completed_phases: 7
  total_plans: 6
  completed_plans: 6
  percent: 88
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-10-11)

**Core value:** Every photo and video on the iPhone reaches the PC as its untouched original, including both halves of Live Photos, and nothing is ever reported as backed up unless the PC has verified it.
**Current focus** · [Boreal v3](../docs/boreal.md) on `mewt-photos-redesign`. Phase 3 displays local thumbnails and the last three confirmed transfers in completion order. History retains 20 events per pairing for up to five server URL and device ID combinations. Older run records remain readable and require a fresh plan before backup. Test local and iCloud-only previews, permission loss, interrupted retries, server changes and relaunch on iPhone before attributing device results.

## Current Position

Phase 08 remains open. The [build log](../docs/ios-builds.md) records device confirmation for builds 38 and 39. Builds 40 and 41 await recorded device checks. Boreal v3 Phases 1-3 are committed above the separate server commit `b0a8327`. Record the installed revision before attributing a result to a build.

The current everyday destination is the [Mac mini](../docs/setup-linux-mint.md). Windows remains an optional server and the installation workstation. Earlier phase notes below describe decisions at the time they were made.

Progress: [████████░░] 7 of 8 roadmap phases closed (requirements: 51 of 59 complete, see REQUIREMENTS.md)

## Metrics

Per-plan duration metrics were only kept for Phase 1 and are no longer tracked. Builds and device results are in
`docs/ios-builds.md`; phase evidence is in each phase's `*-GATE.md`.

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- [Roadmap]: Spikes first. Phase 1 (build, install, pair) and Phase 2 (feasibility on the real iPhone) come before any feature work.
- [Roadmap]: Hard gate after Phase 2. If app-exported files are not byte-identical to the USB originals (FEAS-03), stop and re-plan the whole project.
- [Roadmap]: Server patches are Phase 3, Windows-only, can run alongside Phases 1-2, and must finish before Phase 4.
- [Roadmap]: Photos before videos. Phase 5 backs up photos; videos, Live Photos, iCloud and retry follow in Phase 6.
- [Roadmap]: Research "Conflicts to resolve" adopted as written (JSON store, macos-26 with explicit Xcode, NSAllowsLocalNetworking only, Swift 6 core / Swift 5 app, sequential uploads, 8 MiB chunks).
- [Phase 01]: Server vitest runs on windows-latest (engine test asserts Windows case-insensitive filenames); typecheck and guarded iOS steps stay on ubuntu-24.04
- [Phase 01]: Repo mewtcor/mewtphotos is private with default branch main; commits on main allowed (git.allow_default_branch_commits true). The repo was renamed from photosync on 2026-10-26.
- [Phase 01]: Plan 02: Swift Testing works under swift test on Swift 6.4 Linux; NetworkFailure maps URLError to NSURLErrorDomain explicitly so Linux and iPhone agree

- [Phase 08]: Dark-only card theme (`Theme.swift`), violet accent, arch-m icon (`ios/art/`). No wording or logic changes.
- [Phase 08]: Everything renamed to Mewt Photos / MewtPhotos, bundle ID included. The phone pairs once more; the server moves `%LOCALAPPDATA%\PhotoSync` and its database to the new names on first start (tested in `tests/datadir.test.ts`).

### Pending Todos

- ~~Device-check build 38~~ Done 2026-10-26: works on the phone, owner approved the UI. Check the branch and review status before any merge.
- Check the installed build, saved pairing and overnight run status before testing the new interface. Preserve the current installation and backup data.
- ~~Device-test Retry (REP-04)~~ Done 2026-10-26: forced failures, retried, phone totals matched the PC.
- ~~Device-verify `c272a40`~~ Done 2026-10-26: passed on the phone (unfinished run picks up photos taken since it started).
- ~~Re-check Live Photo IMG_8068~~ Done 2026-10-26: both halves (HEIC and MOV) are in the backup folder.
- Parked: iCloud-only downloads (CLOUD-01..03); slow-mo, HDR/Dolby Vision, Cinematic, ProRes; edited versions not backed up.
- Known v1 gaps: no "paused" message or automatic resume (UP-04); hidden photos not backed up (LIB-05).

### Blockers/Concerns

- No Mac and no debugger: every device test is push, CI build, AltStore install, try on the phone. Plan on about 25 Mac builds a month until Phase 1 records real billed minutes.
- Largest unknowns are Apple-device behaviours (original bytes from PhotoKit, iCloud-only items, video speed); Phase 2 turns them into measured facts.
- Safari-uploaded items carry no item identity, so the Phase 4 "not on PC" count may shrink once content hashes match at run time.

## Deferred Items

Items acknowledged and deferred, most recent first:

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Coverage | Hidden photos (LIB-05): the app sees 0 hidden items | Accepted limit | 2026-10-13 | v1 |
| Resilience | "Paused" message and automatic resume (UP-04) | Gap | 2026-10-13 | v1 |
| Originals | Slow-mo, HDR / Dolby Vision, Cinematic, ProRes checks (ORIG-03) | Parked | 2026-10-13 | v1 |
| iCloud | Download iCloud-only items (CLOUD-01..03) | Parked | 2026-10-13 | v1 |
| Edits | Back up edited versions (EDIT-01..04) | v2 | 2026-10-11 | v2 |

## Session Continuity

Last session: 2026-12-28
Stopped at: Boreal v3 Phases 1-3 committed. Swift 6.1.2 unit and contract tests passed in Ubuntu WSL. Device result pending; see the build log for iOS builds.
Resume file: [Opus 5.6 handoff](../HANDOFF.md)
