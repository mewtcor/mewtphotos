# Mac mini (`mewtMini` · Linux Mint) 24/7 Server Setup & Migration Guide

Run Mewt Photos continuously on your Mac mini (`mewtMini`, `192.168.4.20`, Linux Mint 22.3),
storing backups on the external 1 TB drive at `/mnt/external/Media/iphonePhotosBackup`
(shared over Samba as `\\192.168.4.20\External\Media\iphonePhotosBackup`).

> **Port note:** Port `8787` on `mewtMini` is already used by `altkeeper`. Mewt Photos runs on
> port **`8788`** (`http://192.168.4.20:8788` for the iPhone; `http://127.0.0.1:8788/dashboard`
> for the admin dashboard, or `http://192.168.4.20:8788/dashboard` from home devices once a dashboard
> password is set — see section 2).

## 1. Docker Compose Deployment (Recommended — Matches `mewtplay-server` & `audiobookshelf`)

The server lives in `/home/mewt/codes/mewtphotos` and runs as `mewtphotos-server` via Docker Compose
(`network_mode: host`, `user: 1000:1000`, `restart: unless-stopped`):

```bash
cd /home/mewt/codes/mewtphotos
mkdir -p data /mnt/external/Media/iphonePhotosBackup
docker compose -f deploy/linux-mint/docker-compose.yml up -d --build
```

Check status, health, and logs (including the startup pairing QR code):
```bash
docker ps --filter name=mewtphotos-server
docker logs --tail 50 mewtphotos-server
curl -s http://127.0.0.1:8788/api/v1/health
```

Run an on-demand full SHA-256 verification pass inside the container:
```bash
docker exec mewtphotos-server npm run verify
```

## 2. Accessing the Dashboard

On `mewtMini` itself, **http://127.0.0.1:8788/dashboard** works with no password, as before.

### From other devices on the home Wi-Fi (dashboard password)

LAN access to the dashboard and `/api/v1/admin/*` is **off until you set a dashboard password**; until then
other devices get `403 admin_local_only`. Set it inside the container (hidden prompt, asked twice; the password
is never passed as an argument and is stored only as a salted scrypt hash in the database):

```bash
docker exec -it mewtphotos-server node --disable-warning=ExperimentalWarning server/set-admin-password.ts
```

Run it from the laptop with `ssh mewt@192.168.4.20` first. Type the password yourself; never paste it into
chats or notes.

Then open **http://192.168.4.20:8788/dashboard** from any device on the home network and log in. The
**Photo Backup** tile on the mewtMini homepage (`http://192.168.4.20:3000`) links straight here. The session
lasts 30 days (use **Log out** on the dashboard to end it early). Wrong passwords are throttled per device.

Change the password by running the same command again; remove it (back to loopback-only) with:

```bash
docker exec -it mewtphotos-server node --disable-warning=ExperimentalWarning server/set-admin-password.ts --clear
```

Changing or clearing the password signs out every logged-in dashboard. No container restart is needed.
Traffic is plain HTTP, so only use this on Wi-Fi you trust.

![Dashboard login page on another home device](images/dashboard-login.png)

> **Asked for a pairing code instead of a password?** You opened `http://192.168.4.20:8788/` (the phone
> pairing page), not `/dashboard`. Add `/dashboard` to the address.

### Without a password: SSH port forwarding

```powershell
ssh -L 8788:127.0.0.1:8788 mewt@192.168.4.20
```

Then open **http://127.0.0.1:8788/dashboard** in your Windows browser to view live transfers,
logs, settings, paired devices, and the QR pairing code.

## 3. Optional Native `systemd` Units

If you ever prefer running directly with host Node.js (≥ 22.18) instead of Docker, pre-configured
units are also provided in `deploy/linux-mint/`:
- `mewtphotos.env.example` (pinned to `192.168.4.20:8788` and `/mnt/external/Media/iphonePhotosBackup`)
- `mewtphotos.service` (includes `RequiresMountsFor=/mnt/external`)
- `mewtphotos-verify.service` & `mewtphotos-verify.timer` (weekly SHA-256 integrity check)

If you enable UFW on `mewtMini`, allow your `/22` LAN subnet on port `8788`:
```bash
sudo ufw allow from 192.168.4.0/22 to any port 8788 proto tcp
```

## 4. Migrating Existing Windows Backups & `mewtphotos.db`

Because `mewtphotos.db` stores absolute Windows paths (`C:\Users\...\Pictures\iPhone Backup\YYYY\MM\...`),
rewrite them before starting `mewtphotos-server` on migrated data so your existing archive, `asset_id`
history, and iPhone device key carry over seamlessly without re-uploading:

1. **Stop Mewt Photos** on Windows and stop the container on `mewtMini`:
   ```bash
   docker stop mewtphotos-server
   ```
2. **Copy the backup folder contents** from Windows into `/mnt/external/Media/iphonePhotosBackup`
   (e.g., via Samba `\\192.168.4.20\External\Media\iphonePhotosBackup` or `rsync`, preserving `YYYY/MM/...`).
3. **Copy `%LOCALAPPDATA%\MewtPhotos\mewtphotos.db`** (plus any `-wal`/`-shm` files if present)
   to `/home/mewt/codes/mewtphotos/data/mewtphotos.db` (keep a backup copy on Windows).
4. **Dry-run, then apply the path migration script** (replace `YourName` with your Windows path):
   ```bash
   docker run --rm --user 1000:1000 \
     -v /home/mewt/codes/mewtphotos/data:/home/mewt/codes/mewtphotos/data \
     linux-mint-mewtphotos \
     node --disable-warning=ExperimentalWarning scripts/migrate-db-paths.ts \
     --db /home/mewt/codes/mewtphotos/data/mewtphotos.db \
     --from "C:\Users\YourName\Pictures\iPhone Backup" \
     --to "/mnt/external/Media/iphonePhotosBackup" \
     --dry-run
   ```
   Remove `--dry-run` to apply.
5. **Cryptographically verify every migrated file on disk:**
   ```bash
   docker start mewtphotos-server
   docker exec mewtphotos-server npm run verify
   ```
   Confirm `0 missing, 0 corrupt, 0 database problems`.
6. **Point your iPhone at `mewtMini`:**
   Open **Mewt Photos** → **Server** tab → **Edit address** → enter **`http://192.168.4.20:8788`** → **Save**.
   Your existing Keychain device key stays valid without re-pairing, **if** this database was migrated
   from the same laptop database the phone was paired with. Otherwise pair again (section 5).

## 5. Pointing the iPhone app at the Mac mini

Each server (laptop and Mac mini) keeps its own list of paired phones, so a laptop pairing code does not
work on the Mac mini. If the app shows a connection issue after you change the address, pair with the Mac mini:

1. Get a code (valid about 10 minutes) from the Mac mini dashboard, or over SSH:
   ```bash
   ssh mewt@192.168.4.20 'curl -s http://127.0.0.1:8788/api/v1/admin/pairing'
   ```
   The JSON has `code`, `expiresAt` and a `qrSvg` QR code.
2. In the app, set the server to **`http://192.168.4.20:8788`**, enter the code (or scan the QR) and tap **Pair**.
3. Tap **Back up**. No laptop or `Start Backup.cmd` is involved.

To check that the phone can reach the server at all, open `http://192.168.4.20:8788/api/v1/health` in Safari
on the phone. It should show `{"ok":true,...}`.

## 6. Updating the server on mewtMini

`/home/mewt/codes/mewtphotos` is a plain copy, not a git checkout. From the laptop repo:

1. **Wait until no backup is running.** Rebuilding restarts the container and cuts off an upload in progress.
2. Keep a rollback copy:
   ```bash
   ssh mewt@192.168.4.20 'cd /home/mewt/codes && \
     tar czf mewtphotos-code-backup-$(date +%Y%m%d).tgz --exclude=mewtphotos/data --exclude=mewtphotos/ios mewtphotos && \
     cp mewtphotos/data/mewtphotos.db mewtphotos-db-backup-$(date +%Y%m%d).db && \
     docker image tag linux-mint-mewtphotos:latest linux-mint-mewtphotos:previous'
   ```
3. Copy the committed code over and rebuild:
   ```bash
   git archive HEAD -- server shared web scripts deploy docs package.json package-lock.json tsconfig.json vite.config.ts README.md \
     | ssh mewt@192.168.4.20 'cd /home/mewt/codes/mewtphotos && tar xf -'
   ssh mewt@192.168.4.20 'cd /home/mewt/codes/mewtphotos/deploy/linux-mint && docker compose up -d --build'
   ```
4. Check: `docker ps` shows `(healthy)`, `curl http://192.168.4.20:8788/api/v1/health` returns `ok`, and the
   phone still backs up without re-pairing (the database, and so the pairings, are untouched).

Rollback: retag `linux-mint-mewtphotos:previous` as `latest`, restore the tarball, then
`docker compose up -d` (no `--build`).
