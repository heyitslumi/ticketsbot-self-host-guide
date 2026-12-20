# Updating & Maintaining This Guide

## Upgrading an existing self-hosted bot

1. Pull the latest guide changes:
   ```bash
   git pull
   ```
2. Check if any new variables were added to [`.env.example`](../.env.example) and copy them into your `.env`.
   - **Upgrading from the older 2025/early-2026 guide?** You will need to:
     - Add `WHITELABEL_TOKEN_KEYS` (`echo "1:$(openssl rand -base64 32)"`), `WHITELABEL_TOKEN_ACTIVE_KEY_VERSION=1`, `BOT_OWNER_ID`, and `WS_URL` to `.env`.
     - Update your Discord OAuth2 Redirect URI to `${DASHBOARD_URL}/oauth2/callback`.
     - Apply the 2026 database migration to your existing `postgres` database:
       ```bash
       docker compose exec -T postgres psql -U postgres -d ticketsbot < db/migrations/15-2026-updates.sql
       ```
     - Remove the old `kafka` container if it's still running (`docker compose up -d --remove-orphans`).
3. Pull new images, rebuild the dashboard, and restart:
   ```bash
   docker compose pull
   docker compose up -d --build --remove-orphans
   ```
4. Re-register slash commands if commands changed:
   ```bash
   ./scripts/register-commands.sh
   ```

---

## How to keep this guide up to date with `TicketsBot-cloud`

All bot containers come from [`TicketsBot-cloud`](https://github.com/orgs/TicketsBot-cloud/repositories) and publish commit-tagged images to [GHCR (`ghcr.io/ticketsbot-cloud/*`)](https://github.com/orgs/TicketsBot-cloud/packages).

### 1. Check for upstream updates

Run the built-in update checker:

```bash
./scripts/check-updates.sh
```

It compares every pinned image SHA in [`docker-compose.yaml`](../docker-compose.yaml) against the latest commit on each `TicketsBot-cloud` repo, checks whether a matching `ghcr.io/ticketsbot-cloud/*:<sha>` image is already published, and prints the latest commits in `TicketsBot-cloud/database`.

### 2. Review upstream changes before bumping

Before changing any pinned commit SHA in [`docker-compose.yaml`](../docker-compose.yaml) (and `COMMIT_HASH` in [`docker/dashboard.Dockerfile`](../docker/dashboard.Dockerfile)):

1. **Database schema (`TicketsBot-cloud/database`)**:
   - Check new commits for changes to `Schema()` methods or `sql/*/schema.sql`.
   - Add an idempotent migration file under `db/migrations/` for existing installs, and regenerate `db/init-main.sql` for fresh installs.
2. **Environment variables**:
   - Check `config/config.go` (Go services), `src/config.rs` (Rust services in `tickets.rs`), and `frontend/.env.example` + `frontend/src/lib/constants.ts` (dashboard frontend) for new required env vars.
3. **Verify before pushing**:
   ```bash
   # Validate compose syntax for base + all profiles
   docker compose --env-file .env.example --profile minio --profile gdpr --profile cleanup --profile server-counter config -q

   # Test-build the dashboard frontend
   docker build -f docker/dashboard.Dockerfile \
     --build-arg VITE_BASE_URL=http://localhost:5000 \
     --build-arg VITE_API_URL=http://localhost:8082 \
     --build-arg VITE_WS_URL=ws://localhost:8082 \
     --build-arg VITE_BOT_ID=123456789012345678 \
     .
   ```
