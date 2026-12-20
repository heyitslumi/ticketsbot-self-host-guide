# Optional Profiles (Addons)

Optional services are built directly into [`docker-compose.yaml`](../docker-compose.yaml) using Docker Compose **profiles** — you don't need to copy-paste YAML blocks or maintain extra compose files.

To enable one or more profiles, set `COMPOSE_PROFILES` in `.env`:

```env
COMPOSE_PROFILES=minio,gdpr,cleanup
```

Then start or update your stack:

```bash
docker compose up -d
```

*(You can also enable a profile for a single command with `docker compose --profile minio up -d`.)*

---

## `minio` — Built-in S3 Storage

Runs a local [MinIO](https://min.io/) server (`minio`) plus a one-shot setup container (`minio-setup`) that creates your archive bucket automatically.

Required `.env` settings:

```env
COMPOSE_PROFILES=minio
S3_ENDPOINT=minio:9000
S3_ACCESS=ticketsbot
S3_SECRET=<random-password>
S3_ARCHIVE_BUCKET=archive
S3_SECURE=false
```

- **MinIO Web Console:** `http://localhost:9001` (login with `S3_ACCESS` / `S3_SECRET`)
- **MinIO S3 API:** `http://localhost:9000` (data stored in `./miniodata`)

---

## `gdpr` — GDPR Worker

Runs `gdpr-worker` to process `/gdpr` data export and deletion requests.

By default, `gdpr-worker` reuses your main `S3_*` and `S3_ARCHIVE_BUCKET` settings for export files. If you want exports stored in a separate bucket or S3 endpoint, set `S3_EXPORT_*` in `.env`.

---

## `cleanup` — Data Removal & Cleanup Daemon

Runs two maintenance services:
- **`data-removal-service`** — purges stale cached users/members from `postgres-cache` after `DATA_REMOVAL_THRESHOLD_DAYS` (default `30` days).
- **`clean-up-daemon`** — deletes transcripts and guild data after the bot has been removed from a server for 30 days.

Optional `.env` settings (defaults are safe dry-run mode `PROD_MODE=false` until you flip them to `true`):

```env
DATA_REMOVAL_PROD_MODE=true
DATA_REMOVAL_DAEMON_MODE=true
DATA_REMOVAL_DAEMON_FREQUENCY=1h
DATA_REMOVAL_THRESHOLD_DAYS=30
CLEANUPDAEMON_PROD_MODE=true
CLEANUPDAEMON_ONESHOT=false
```

---

## `server-counter` — Server Count API & Stats Channel Updater

Runs:
- **`server-counter`** — exposes the bot's guild count at `http://localhost:8089/total`.
- **`stats-channel-updater`** — periodically renames a Discord channel in your admin server with the total guild count.

Required `.env` setting for the Discord channel updater:

```env
STATS_CHANNEL_ID=<discord-channel-id>
```

> **Note:** `stats-channel-updater` was removed from `TicketsBot-cloud/tickets.rs` CI builds, so it uses the legacy `ghcr.io/ticketsbot/statschannelupdater:latest` image.
