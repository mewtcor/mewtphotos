# Mewt Photos

Back up iPhone originals over home Wi-Fi to a Mac mini running Linux Mint or a Windows 11 PC.
The native iPhone app is the everyday client. The server stores the files locally and leaves the
phone library untouched. Safari and Shortcuts remain available for selected files.

- **iPhone app** · [Install or refresh with AltStore](docs/ios-install.md). Full Photos access is
  required for a library check or backup. Use **Backup** to start or continue a run, **Library**
  to inspect items and **Server** for pairing, settings and diagnostics.
- **Storage** · [Mac mini setup](docs/setup-linux-mint.md) or [Windows setup](docs/setup-windows.md).
  Each server maintains its own pairing and archive.
- **Integrity** · The server checks the stored bytes before acknowledging a new upload.
  The app distinguishes library matches, transfer results and archive verification.
- **Interface work** · [Boreal v3](docs/boreal.md) is implemented through Phase 3. Device checks are pending.
  See the [Opus 5.6 handoff](HANDOFF.md) for outstanding checks and the [build log](docs/ios-builds.md) for installed versions.

## Everyday backups: the Mac mini (no laptop needed)

The Mac mini (`mewtMini`, `192.168.4.20`) runs Mewt Photos 24/7 in Docker. It starts on its own after a
reboot, so there is nothing to launch: open the **Mewt Photos** iPhone app and tap **Back up**.

| | Mac mini (everyday) | Windows laptop (optional) |
|---|---|---|
| Server address in the app | `http://192.168.4.20:8788` | `http://<laptop IP>:8787` |
| How it runs | Always on (Docker, `restart: unless-stopped`) | Only while `Start Backup.cmd` is open |
| Backup folder | `/mnt/external/Media/iphonePhotosBackup` | `Pictures\iPhone Backup` |
| Dashboard | `http://192.168.4.20:8788/dashboard` (password) or the **Photo Backup** tile on the mewtMini homepage | `http://127.0.0.1:8787/dashboard` |

Each server keeps its own pairing. After you change the address in the app, pair once with **that** server's
code. See [Mac mini setup](docs/setup-linux-mint.md#5-pointing-the-iphone-app-at-the-mac-mini).

## Safari quick start with a Windows server

1. Double-click **`Start Backup.cmd`** (or run `.\scripts\start-backup.ps1` in PowerShell).
   The first run installs dependencies into this folder and builds the web pages.
2. The dashboard opens at `http://127.0.0.1:8787/dashboard`. Confirm or change the backup folder
   (default: your Pictures folder, `iPhone Backup`).
3. With the iPhone on the same Wi-Fi, scan the QR code with the Camera app and tap **Pair**.
4. Tap **Choose photos & videos**, pick items, and keep Safari open until the list finishes.
5. Read the result line and, on the PC, press **Verify now** whenever you want to re-check the stored files.

To stop, just close the dashboard tab (the app waits for any running backup) or press **Stop backup app**.

Next time: start the app, open the saved page on the iPhone (Share → Add to Home Screen), pick, done.

Guides: [Windows setup](docs/setup-windows.md) · [Mac mini (Linux Mint) setup](docs/setup-linux-mint.md) · [Troubleshooting](docs/troubleshooting.md) ·
[Apple Shortcut](docs/ios-shortcut.md) · [iPhone test checklist](docs/iphone-test-checklist.md) ·
[API](docs/api.md) · [Original iOS proposal](docs/ROADMAP_IOS_COMPANION.md) ·
[Install the iPhone app](docs/ios-install.md) · [iOS build log](docs/ios-builds.md)

## Native iPhone behaviour and testing

The app backs up originals. Edited versions are excluded. Live Photos require both the still
and video. An iCloud-only original that cannot be read locally is unavailable. Keep the app
open for a manual run. If interrupted, use **Back up** to continue the unfinished work.
Automatic overnight backup is opportunistic. Its enabled state does not guarantee a run.

The [build log](docs/ios-builds.md) records device tests for Live Photos, video resume,
retry and the interface. Build 39 was confirmed working. Builds 40 and 41 are recorded as
awaiting device checks. Check the installed build and Git revision before testing newer code.
Use the [iPhone checklist](docs/iphone-test-checklist.md) to record new results.

## Safari and Shortcut limits

- **Selection only.** These clients can report on the files you choose. Only the native app
  compares the accessible library with held identifiers. A successful Safari transfer cannot
  establish whole-library coverage.
- **Originals vs. converted copies.** When picking from the Photo Library, iOS may give Safari a converted
  copy (HEIC → JPEG, re-encoded video) depending on the picker's *Options* and on the iOS version. The app
  stores exactly the bytes iOS delivers and never converts, compresses, or strips metadata itself. Whether
  those bytes are the camera original must be checked on your device (see the checklist).
- **Safari Live Photos** arrive as the still image only. The paired video is not available to web pages.
- **Keep Safari open.** iOS suspends Safari when the phone locks or you switch apps. The page detects
  this, says so, and resumes interrupted files from where they stopped.
- **Already-synced photos are skipped, but each one is still read on the iPhone.** A browser has no stable
  photo identifier, so the page hashes each selected file locally and asks the PC whether it has that
  content. Known files are not sent. If you turn the check off, files are sent first and recognised as
  duplicates afterwards (still never stored twice).
- **"End-to-end verified"** means the hash computed in Safari matched the bytes on the PC's disk. It proves
  the transfer and the disk write, not that Safari received the original from Photos.

## How it works

All three clients use the [local API](docs/api.md). The native SwiftUI app reads originals
through PhotoKit and checks which items the paired server holds. Eligible small resources
can use a single request. Larger resources use resumable uploads. The dashboard reports
activity and can request an archive verification pass.

### Resumable uploads

1. `POST /uploads` reserves a temp file in `<backup folder>\.incoming`.
2. `PATCH /uploads/:id` appends 8 MB chunks at an explicit offset. After any interruption the client asks
   for the real offset (measured from the file on disk) and continues.
3. `POST /uploads/:id/finish`: flush to disk → re-read and SHA-256 → compare with the sender's hash if given
   → duplicate check by hash (the existing copy is itself re-hashed before being trusted) → pick a
   collision-safe name → record intent → atomic rename → commit. Only then does the client get success.

A crash at any point leaves either a resumable partial upload or a verified file; startup recovery
finishes or rolls back anything in between.

### Folder layout and dates

`YYYY\MM` comes from the capture date embedded in the file (EXIF `DateTimeOriginal`, or the QuickTime
creation time for MOV/MP4). Fallback when there is none: the file's modification time as reported by the
sender, then the upload date. The source used is recorded per file (`date_source`). Organising never
modifies file content; you can turn it off in the dashboard.

Same name, different content → `IMG_0001 (2).HEIC`. Existing files are never overwritten.

## Architecture decisions

| Decision | Why |
|---|---|
| One npm package (`server/`, `web/`, `shared/`) instead of a workspace monorepo | Three small folders share types by relative import; workspaces added tooling without benefit. |
| Server runs TypeScript directly (Node ≥ 22.18), no build step | Fewer moving parts; only the web UI is bundled. |
| Node's built-in `node:sqlite` instead of `better-sqlite3` | Same SQLite engine, nothing to compile on Windows. It is still flagged experimental by Node, hence the pinned minimum version. WAL mode, `synchronous=FULL`. |
| Own offset-based chunk protocol instead of tus | About 100 lines, fully under test, and lets finalization own hashing and placement. Semantics mirror tus (`Upload-Offset`), and the native app can resume interrupted transfers. |
| SHA-256 implemented in JS for the phone page | Safari disables `crypto.subtle` on `http://` pages, and it cannot hash a multi-GB file in pieces anyway. Verified against `node:crypto`. |
| Plain HTTP, not HTTPS | A self-signed certificate must be manually trusted on iOS and breaks QR-scan simplicity. The trade-off: traffic and the device key are readable by others on the same Wi-Fi. Use a network you trust. |
| Dashboard has no login on the server computer itself; LAN access needs an optional password | On `127.0.0.1` (loopback socket and loopback `Host` header) nothing changes. Other home devices can use it only after the owner sets a dashboard password with `npm run set-admin-password`. |
| Database outside the backup folder (`%LOCALAPPDATA%\MewtPhotos`) | The backup folder contains only your photos (plus `.incoming` during transfers) and can be changed without losing history. |
| Server-Sent Events for live dashboard updates | One-way, built into browsers, no extra dependency. |
| No Electron | The server exports `buildApp()`; a Tauri shell can later start it as a sidecar and load the same dashboard URL. |

## Security summary

- Listens on `127.0.0.1` and the PC's Wi-Fi/Ethernet address only; every request must also come from a
  private-range address. No port forwarding, tunnelling, or cloud service is used or needed.
- Pairing: one-time 8-character code (10 minutes, rotates on use, wrong guesses throttled per address).
  The iPhone receives a random 256-bit key; the PC stores only its SHA-256. Remove a device from the dashboard to revoke it.
- Filenames are reduced to a safe single name; every write path is checked to be inside the backup folder.
- Only photo/video file types are accepted; per-file size limit, optional total quota, minimum free space.
- Dashboard: no password on the server computer itself (`127.0.0.1`). Other devices on the home network are
  refused (`403`) unless a dashboard password has been set with `npm run set-admin-password` (hidden prompt,
  never an argument; `-- --clear` removes it). The password is stored only as a salted scrypt hash. Logging in
  sets an `HttpOnly`, `SameSite=Strict` session cookie (random 256-bit token, 30 days; the server keeps only its
  SHA-256). Wrong passwords are throttled per address. Changing or clearing the password signs out every session.
- Cross-origin browser requests are rejected, so a website you visit cannot drive the API.
- Logs contain filenames and events, never keys, pairing codes, passwords, session tokens, or file content.
- The app adds **no firewall rules**. Windows may ask once whether to allow Node.js; allow *Private* only.

Known gaps, deliberately left: no HTTPS (above), so the dashboard password and session cookie cross the LAN
unencrypted; anyone logged into the PC can open the dashboard;
quota and free-space checks are made when an upload starts, so several simultaneous large uploads can
overshoot slightly; the log file is not rotated.

## Commands

| Command | Purpose |
|---|---|
| `Start Backup.cmd` / `scripts\start-backup.ps1 [-Port 8787] [-NoBrowser]` | Start the app |
| `npm run verify` | Re-hash every stored file and check the database (exit code 1 on problems) |
| `npm run set-admin-password` / `npm run set-admin-password -- --clear` | Set (hidden prompt) or remove the dashboard password for other devices on the home network |
| `npm test` | Automated tests |
| `npm run typecheck` | Strict TypeScript check |
| `npm run build` | Rebuild the web pages after changing `web/` |

Environment variables (optional): `MEWTPHOTOS_PORT`, `MEWTPHOTOS_HOST` (force a specific local address),
`MEWTPHOTOS_DATA_DIR` (database and log location).
