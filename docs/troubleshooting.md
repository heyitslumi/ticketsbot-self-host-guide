# Troubleshooting

## 1. `Invalid whitelabel token key configuration` / `api` or `worker` crashes on startup

Upstream `worker`, `api`, `autoclosedaemon`, and `cleanupdaemon` require a 32-byte AES keyring for encrypting whitelabel bot tokens at rest, even if you don't use whitelabel bots.

Generate one and add it to `.env`:

```bash
echo "1:$(openssl rand -base64 32)"
```

```env
WHITELABEL_TOKEN_KEYS=1:<generated-base64>
WHITELABEL_TOKEN_ACTIVE_KEY_VERSION=1
```

Then restart: `docker compose up -d`.

---

## 2. `OAUTH_REDIRECT_URI must be ".../oauth2/callback"` or `Invalid OAuth2 redirect_uri`

1. In `.env`, make sure `DASHBOARD_URL` matches the exact URL you open in your browser (no trailing slash).
2. In the Discord Developer Portal → **OAuth2 → Redirects**, add `${DASHBOARD_URL}/oauth2/callback` (note `/oauth2/callback`, **not** `/callback`).
3. Whenever you change `DASHBOARD_URL`, `API_URL`, or `WS_URL`, rebuild the dashboard frontend:
   ```bash
   docker compose up -d --build --force-recreate dashboard
   ```

---

## 3. `The specified interactions endpoint url could not be verified`

Discord cannot reach `localhost` or private LAN IPs. Your `http-gateway` container (port `8080`) must be exposed over public HTTPS (see [Reverse Proxy Setup](./reverse-proxy.md)), and the URL in Discord Developer Portal must be:

```text
https://gateway.example.com/handle/<DISCORD_BOT_CLIENT_ID>
```

Also double-check `DISCORD_BOT_PUBLIC_KEY` and `DISCORD_BOT_CLIENT_ID` in `.env`, and check `docker compose logs http-gateway` when clicking Save in Discord.

---

## 4. `no active bucket` when closing a ticket

`postgres-archive` only runs `/docker-entrypoint-initdb.d/00-init.sh` on a **fresh** `pgarchivedata` directory. If you started `postgres-archive` before setting `S3_ENDPOINT` / `S3_ARCHIVE_BUCKET` in `.env`, register the bucket manually (replace the URL and bucket name):

```bash
docker compose exec postgres-archive psql -U postgres -d archive -c "
INSERT INTO buckets (id, endpoint_url, name, active)
VALUES ('b77cc1a0-91ec-4d64-bb6d-21717737ea3c', 'http://minio:9000', 'archive', TRUE)
ON CONFLICT (id) DO UPDATE SET endpoint_url = EXCLUDED.endpoint_url, name = EXCLUDED.name, active = TRUE;
"
```

*(Use `https://...` if `S3_SECURE=true`, or `http://minio:9000` for built-in MinIO with `S3_SECURE=false`.)*

---

## 5. Dashboard login keeps looping back to the login page

Make sure:
1. You have invited the bot to a server where you are the owner or have Administrator permissions, and ran `/setup auto`.
2. `cachesync` and `sharder-main` are running and healthy (`docker compose logs sharder-main cachesync`) so `postgres-cache` knows which servers the bot is in.
3. Your reverse proxy forwards `api.example.com` correctly and `API_URL` / `WS_URL` match the URLs compiled into `dashboard`.

---

## 6. Container exited with code `132` (`SIGILL`)

Your CPU does not support **AVX2**, which the upstream prebuilt Rust/Go images require. Check with:

```bash
grep -o avx2 /proc/cpuinfo | head -n 1
```

If nothing is printed, you'll need a host CPU with AVX2 (or compile the services from source without AVX2 flags).

---

## 7. Postgres warning: `database was created using collation version 2.xx, but the operating system provides version 2.yy`

Refresh the collation version inside each Postgres container:

```bash
docker compose exec postgres psql -U postgres -d ticketsbot -c "ALTER DATABASE ticketsbot REFRESH COLLATION VERSION;"
docker compose exec postgres-cache psql -U postgres -d botcache -c "ALTER DATABASE botcache REFRESH COLLATION VERSION;"
docker compose exec postgres-archive psql -U postgres -d archive -c "ALTER DATABASE archive REFRESH COLLATION VERSION;"
```
