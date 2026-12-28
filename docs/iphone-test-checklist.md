# iPhone test checklist

Record the build, Git revision, iOS version, phone model, server version and date.
Use the [build log](ios-builds.md) for earlier device evidence. Keep credentials, pairing
codes, filenames and personal thumbnails out of shared reports.

## Native app · Boreal regression checks

Use a test server or an isolated test archive and a phone library suitable for a full scan.
A normal native backup may process the entire library. Use preview fixtures for failure cases
that would otherwise require changing a real archive. Do not remove a real companion file.

### Existing behaviour to preserve

- [ ] Pair, relaunch and confirm the selected server. Check QR and manual pairing, alerts,
      diagnostics and log export. Verify that a server change clears the previous result.
- [ ] Denied and limited access prevent whole-library backup. Granting full access allows recount.
- [ ] During a fresh check, old totals stay under Last run. Simulate a failed refresh after
      a complete result and confirm the screen no longer claims current success.
- [ ] Back up a still, a Live Photo and a video. Verify both Live Photo parts at the destination.
      Run again. Confirm the server has no additional copies of the same content.
- [ ] Stop an unfinished run, take a new test photo, then continue. Check the new item and
      reconcile the final totals. Test Retry for a failed item and for the failed group.
- [ ] Exercise an unavailable original and a missing companion with fixtures. Neither should
      produce an unconditional success message. Check the originals-only notice.
- [ ] Recount the library and verify the server archive separately. Confirm the two actions
      use distinct labels and results. Neither should overwrite the last backup time.

### Boreal Phases 2 and 3 · pending device validation

- [ ] Test existing Obsidian and Boreal settings across upgrades. Inspect Boreal day and night,
      alerts, sheets, the scanner, long filenames, large text, VoiceOver and the final list row.
- [ ] Check the folder with zero, one and three thumbnails. Change server or revoke access.
      Old thumbnails disappear. Hide or delete a disposable test photo while the list is visible.
      Confirm no hidden preview appears, and iCloud-only files never trigger a preview download.
- [ ] Confirm that the folder and Recent backups use transfer confirmation order, even when
      capture dates differ. Scroll a large library quickly and check for recycled or stale images.
- [ ] Stop a backup, take a new test photo and relaunch. Resume on the same pairing and retry
      a failed item. Check that the newer photo appears and the recorded finish follows the send.
- [ ] Switch to an isolated second server. Its timeline must not inherit the first pairing's
      successes. With `b0a8327`, re-pairing to the original archive can match earlier uploads
      while keeping the new pairing's local history separate.
- [ ] Check speed during a large upload. With no reliable remaining-byte total, ETA stays hidden.
      Status updates do not reset scrolling or start another transfer.
- [ ] A failed or stopped run preserves the last successful time. Reopening the app retains
      the appropriate server's history. No history produces no fabricated timestamp.
- [ ] Check that the overnight setting and last overnight result remain distinct. Record actual
      scheduler observations separately from foreground runs.

### Build 45 · fixes to confirm

Install over build 44 without deleting the app, so pairing is kept.

- [ ] After a recount, plain photos that keep a paired video no longer show Unavailable. The two
      photos reported on build 44 show a normal status.
- [ ] With nothing else pending, the screen can reach All backed up.
- [ ] History, Stop, the options menu, Originals only and View all have no grey background.
      With Button Shapes on, text buttons are underlined.
- [ ] Rows fade out behind the bottom bar and none show below it. The last row can be reached.
- [ ] While a backup is checking, no flat speed line appears. The graph appears once data is sent.
- [ ] A finished batch says Finishing instead of Uploading. This may only show briefly.
- [ ] A normal recount still completes. If possible, add a photo during one and check it is counted.

### Build 46 · fixes to confirm

- [ ] On the Server tab, Theme and Export diagnostics log have no grey background. The Theme menu
      still changes the theme, and Export still opens the share sheet.
- [ ] Backed-up items say On server. No item says Matched or Verified.
- [ ] In Library > All, a newly backed-up item sits in date order with the older ones.
- [ ] The On server filter lists every backed-up item, not only those from the last run.
- [ ] Tapping the storage row on Backup opens Server, and its Storage card shows archive size, free
      space and files stored. With the server unreachable, the card says details appear when connected.
- [ ] Backup and its details say on server. No text says matched.
- [ ] The larger folder fits without clipping, and the main button is still easy to reach.
- [ ] If an item said Check parts because its two originals share a filename, a backup sends the
      second file.

- [ ] Library opens as a photo grid and scrolls smoothly through the whole library. Grid/List is remembered.
- [ ] Filters and search work in both views. Tapping a grid photo opens its details.
- [ ] Every tab has the same header. Tapping the server name opens Server.
- [ ] Server shows connection and storage first. Check it paired, unpaired and offline.
- [ ] After a backup, force-quit and reopen the app. The status settles on the correct result.
- [ ] After the server update, the server count leaves out incomplete pairs, and a second original with
      the same name and type is stored as `NAME (2).ext`.

### Phase 4 · in build 46

- [ ] During a backup, new photos slide into the folder and the glow drifts. Watch heat and battery.
- [ ] Reduce Motion removes sliding prints and aurora drift.
- [ ] The phone vibrates on start, stop and a confirmed finish. It stays silent when the app opens,
      on automatic backups, and with Vibration feedback off.
- [ ] Open Control Center, then the switcher. Private media is obscured in the switcher, from every
      tab and sheet. Temporary inactivity must not stop a run. Backgrounding follows the existing stop policy.

For each check, record pass, fail, blocked or not implemented. Add real evidence to the
[build log](ios-builds.md). The [design plan](boreal.md) explains expected behaviour.

## Safari and optional Shortcut

Use a small selection of photos you also have elsewhere. The following checks exercise
the browser and Shortcut paths.

## 1. Connect and pair

- [ ] `Start Backup.cmd` shows an iPhone address and QR code.
- [ ] Camera scans the QR code and Safari opens the page.
- [ ] Pairing code is pre-filled; **Pair** succeeds; page shows "Connected to …".
- [ ] Dashboard → Paired devices lists the iPhone.
- [ ] Close and reopen Safari: still paired (no code needed).
- [ ] Add to Home Screen, open from the icon: still paired.
- [ ] `http://<PC address>:8787/dashboard` on the iPhone says the dashboard is PC-only.

## 2. Basic transfer

- [ ] Pick 5 photos: all end as *Stored & verified*, result line reads "All selected files transferred
      successfully. Complete iPhone photo library coverage has not been verified."
- [ ] Files exist under `Pictures\iPhone Backup\YYYY\MM\` and open normally.
- [ ] Pick the same 5 again: all *Already backed up*; no extra files on disk.
- [ ] Dashboard → **Verify now**: all present and intact.

## 3. What does iOS actually hand over? (the important one)

For each row, compare the stored file with the item on the phone (Photos → swipe up / ⓘ shows format,
resolution and size).

| Test | Via "Choose photos & videos" | Via "Choose from Files instead" |
|---|---|---|
| HEIC photo: stored extension and size | | |
| Same, with picker *Options → Current + Actual Size* | | n/a |
| ProRAW / DNG photo | | |
| 4K or HDR video: resolution, codec, size | | |
| Live Photo: still only, or still + video? | | |
| Edited photo: edited version or original? | | |
| Screenshot (PNG) | | |
| EXIF kept? (date, camera, GPS in file properties) | | |
| Sorted into the correct Year\Month? | | |

- [ ] Note which path preserves originals on your iOS version and use that one.

## 4. Large files and interruptions

- [ ] A video over 1 GB completes and plays; dashboard shows it verified end to end.
- [ ] During a large upload, lock the phone for 30 seconds, unlock: page shows the "iOS paused" notice
      and the file continues from where it was (not from zero).
- [ ] During an upload, switch to another app for a minute and return: same.
- [ ] Turn Wi-Fi off for 20 seconds mid-upload, then on: resumes, or shows **Retry** which completes.
- [ ] Press Ctrl+C on the PC mid-upload, restart the app: on the phone tap **Retry**; file completes and verifies.
- [ ] Reload the Safari page mid-upload and pick the same video again: does it resume (offset kept) or
      restart? (Depends on whether iOS reports the same file date twice. Either way the result must verify.)
- [ ] Tap **Cancel** mid-batch: unfinished items show *Cancelled*; **Retry** finishes them.
- [ ] 200+ photos in one batch: page stays responsive; counts add up.

## 5. Problem reporting

- [ ] Pick an item stored only in iCloud (with *Optimize iPhone Storage* on): is it downloaded and sent,
      or reported *Unavailable*? It must never be shown as stored if it was not.
- [ ] Set *Keep free on disk* absurdly high in the dashboard, upload: clear "not enough free space"
      on the phone and in the dashboard log. Restore the setting.
- [ ] Remove the device in the dashboard: the phone is asked to pair again.

## 6. Shortcut (optional)

- [ ] Follow [ios-shortcut.md](ios-shortcut.md) and complete its "What to check" list.

## 7. Safety

- [ ] After all tests, the Photos library on the iPhone is unchanged (nothing deleted or modified).
- [ ] iTunes, Apple Devices and AltServer still detect the iPhone as before.
