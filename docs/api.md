# API (version 1)

Base path `/api/v1`. JSON unless noted. Request and response shapes are defined in
[`shared/schemas.ts`](../shared/schemas.ts) (Zod schemas plus TypeScript types) and are the contract
for any client, including the native iOS app.

- **Sender endpoints** need `Authorization: Bearer <device key>` (obtained by pairing).
- **Admin endpoints** (`/admin/...`) answer to the server computer itself (loopback) with no key. Other devices
  on the home network may use them only after a dashboard password is set (`npm run set-admin-password`) and
  they log in via `POST /admin/login`, which sets the `mewtphotos_admin` session cookie. Without a password they
  get `403 admin_local_only`; with one but no valid session, `401 admin_login_required`.
- Errors: non-2xx with `{ "error": "<code>", "message": "<human text>", ... }`.

## Pairing and status

| Method | Path | Body | Returns |
|---|---|---|---|
| GET | `/health` | | `{ ok, name, apiVersion }` (no auth; for discovery) |
| POST | `/pair` | `{ code, deviceName }` | `{ token, deviceId }`. 403 `bad_pairing_code`, 429 `too_many_attempts` |
| GET | `/status` | | `ClientStatus` with device and server names, transfer limits, space and optional archive and capability fields |
| POST | `/verify` | | Starts an archive check. Returns 202 with `{ started: true }` or 409 `verify_running` if one is already running |

Both routes require a paired device. On the current server, `freeBytes` falls back to zero
when the space query fails. `storedFiles` and `storedBytes` aggregate the archive's file rows
across devices. `verifyRunning` and `lastVerifyAt` describe an archive check. A finish time
does not indicate whether every file passed. Older servers may omit optional fields.
The native client also checks `oneShotMetadata`, `pairAssetCheck` and `sameNamePairs` before relying on them.

## Sessions

A session is one backup run. Its summary keeps apart: library count (if the sender can know it),
selected, submitted, received, verified, duplicates, failed, unavailable.

| Method | Path | Body | Returns |
|---|---|---|---|
| POST | `/sessions` | `{ method: "safari"\|"shortcut"\|"native", selectedCount, libraryCount? }` | `SessionSummary` |
| GET | `/sessions/:id` | | `SessionSummary` |
| POST | `/sessions/:id/complete` | `{ unavailableCount? }` | `SessionSummary` |

The session field `libraryCoverageVerified` is always `false` in this version.
The native app performs its own library comparison using [held identifiers](#incremental-check).
Session totals and server-wide file counts cannot substitute for that comparison.

## Resumable upload

1. `POST /uploads` with `{ sessionId, filename, size, mimeType?, lastModified?, assetId?, sha256? }`
   - → `{ uploadId, status: "receiving", offset, size }`. `offset > 0` means an interrupted transfer of
     the same file (same device, name, size and `lastModified`) was found; continue from there.
   - → an `UploadResult` with `status: "duplicate"` if `sha256` was given and that content is already
     stored intact. Nothing needs to be sent.
   - 415 `unsupported_type`, 413 `file_too_large`, 507 `insufficient_space` / `quota_exceeded`.
2. `PATCH /uploads/:id` with header `Upload-Offset: <n>` and the raw bytes as body
   (`Content-Type: application/offset+octet-stream`, any chunk size).
   - → `{ offset }` (also in the `Upload-Offset` response header).
   - 409 `offset_mismatch` with the correct `offset`; 409 `upload_busy`; 413 `too_much_data`; 408 `upload_timeout`.
3. `GET /uploads/:id` → `{ uploadId, status, offset, size }`. Call this after any failure; the offset is
   measured from the bytes actually on disk.
4. `POST /uploads/:id/finish` with `{ sha256? }` → `UploadResult`
   `{ uploadId, status: "verified"|"duplicate", sha256, endToEndVerified, path }`.
   - Returned only after the file is flushed, re-read, hashed, placed and committed.
   - Idempotent: repeat it if the response was lost. `upload_busy` means it is still working.
   - 409 `incomplete` (with `offset`), 422 `hash_mismatch` (nothing stored; start a new upload).
5. `DELETE /uploads/:id` cancels and discards a partial upload.

## One-request upload

`POST /files?filename=<name>[&sessionId=<id>][&sha256=<hex>]` with the file as the raw body and a
`Content-Length` header → `UploadResult`. Not resumable. Without `sessionId`, uploads from one device
within 30 minutes are grouped into one `shortcut` session.

When `oneShotMetadata` is true, the native client can include `assetId`, `hidden`, `pairId`,
`pairName` and `lastModified` query parameters. The iOS fast path currently targets nonempty
parts smaller than 16 MiB. A single-request upload cannot resume at a byte offset.

## Parts of one photo

Uploads sharing a `pairId` are filed in one folder, under one stem when their extensions differ. With
`sameNamePairs`, two parts may have the same extension: each is then stored under its own collision-safe
name, and neither replaces the other. The native app numbers the second (`IMG_1 (2).JPG`). Without that
capability the server answers 409 `pair_name_taken` to the later part, so the app does not send it.
Byte-identical parts are stored as one file, with a record for each.

## Incremental check

`GET /files/<sha256>` → `{ known: true, status: "stored", path }` or `{ known: false, status: "missing" }`.
Known means recorded, passed its last verification, and present on disk at the recorded size.

All three asset routes require a device key. From `b0a8327`, the server matches asset IDs
across all pairings in its archive, including those from before an app reinstall.
Earlier servers may return only the current device's IDs. The iPhone still scopes local
history and resumable work to the selected server URL and device ID.

| Route | Meaning |
| --- | --- |
| `GET /assets/count` | `{ stored }` counts complete photos by asset ID, including IDs no longer in the phone library. |
| `GET /assets/held` | `{ assetIds }` lists the IDs the client compares with its local scan. |
| `POST /assets/check` | Send `{ items: [{ assetId?, sha256?, paired? }, ...] }`, up to 5,000 entries. The response `{ known: boolean[] }` preserves input order. |

For an ID to be held, a verified or duplicate upload must link it to a file whose last
verification passed and whose on-disk size still matches. The list does not separately
check companion resources.

The count leaves out a pair whose other part is not on disk. A pair is recognised by the
`pairId` on its main upload. Main files sent without `pairId` by older builds cannot be
recognised as pairs, so they are counted whether or not the other part was stored.

For an ID-based check on a server advertising `pairAssetCheck`, set `paired: true` for a
Live Photo or RAW pair. The server checks the primary and the linked companion before
returning true. A supplied, known SHA-256 can satisfy the request earlier by content
alone. Use an ID-only paired query to check both parts. With older servers the app
rechecks the individual resources before skipping a pair.

## Admin dashboard

| Method | Path | Purpose |
|---|---|---|
| POST | `/admin/login` | `{ password }` → sets the session cookie. `401 wrong_password`, `429 too_many_attempts`, `403 admin_local_only` when no password is set |
| POST | `/admin/logout` | Ends the current session and clears the cookie |
| GET | `/admin/overview` | Everything the dashboard shows (`Overview`) |
| GET | `/admin/pairing` | Current pairing code, URL and QR code (SVG) |
| PUT | `/admin/settings` | Partial `Settings` update; validates the backup folder |
| POST | `/admin/verify` | Start verification (202). Result appears in `overview.lastVerify` |
| DELETE | `/admin/devices/:id` | Revoke a paired device |
| POST | `/admin/shutdown` | Stop the app |
| GET | `/admin/events` | Server-Sent Events: `change`, `speed { bytesPerSecond }`, `verify { done, total }` |

## Data model (SQLite)

| Table | Holds |
|---|---|
| `devices` | Paired devices: name, SHA-256 of the key, revoked flag |
| `sessions` | Backup runs: method, selected / unavailable / library counts, times |
| `uploads` | Every transfer attempt: status (`receiving`, `finalizing`, `verified`, `duplicate`, `failed`, `cancelled`, `retried`), size, `asset_id`, hash, error |
| `files` | One row per distinct stored content: SHA-256 (unique), path, size, capture date and its source, last verification |
| `logs` | Events shown in the dashboard |
| `settings` | Settings and the last verification report |
