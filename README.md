# Self-Hosting TicketsBot

A clean, up-to-date Docker Compose setup for self-hosting [TicketsBot (`TicketsBot-cloud`)](https://github.com/orgs/TicketsBot-cloud/repositories) — including the bot workers, gateway sharder, React web dashboard, encrypted transcript archiver, and optional built-in MinIO S3 storage.

> **Note:** This is an unofficial community guide forked from [`DanPlayz0/ticketsbot-self-host-guide`](https://github.com/DanPlayz0/ticketsbot-self-host-guide) and maintained against [`TicketsBot-cloud`](https://github.com/orgs/TicketsBot-cloud/repositories).

## Requirements

- **Docker** & **Docker Compose v2** (`docker compose`)
- An **x86_64 CPU with AVX2** (upstream prebuilt images target x86_64/AVX2; ARM is not supported out of the box)
- At least **2 GB RAM** (peak ~500 MB on startup, ~1.5 GB in steady use)
- A **public HTTPS domain** (or Cloudflare Tunnel) pointing to your server — Discord requires a public HTTPS URL for the Interactions Endpoint (`http-gateway`)
- A **Discord Bot Application** created in the [Discord Developer Portal](https://discord.com/developers/applications)

---

## Quick Start

### 1. Clone the repository

```bash
git clone https://github.com/heyitslumi/ticketsbot-self-host-guide.git ticketsbot
cd ticketsbot
```

### 2. Generate `.env` and secrets

Run the interactive setup script — it generates all database passwords, Redis password, JWT secret, AES keys, and the required whitelabel token keyring automatically, and can enable built-in MinIO S3 storage for you:

```bash
./scripts/setup.sh
```

<details>
<summary>Prefer to configure <code>.env</code> manually?</summary>

Copy `.env.example` to `.env` and fill in Sections 1–4 (Discord credentials, URLs, generated secrets, and S3 credentials):

```bash
cp .env.example .env
```

Helper commands for secrets:
- `WHITELABEL_TOKEN_KEYS`: `echo "1:$(openssl rand -base64 32)"`
- `ARCHIVER_AES_KEY`: `openssl rand -hex 16`
- `JWT_SECRET` / `ARCHIVER_ADMIN_AUTH_TOKEN`: `openssl rand -hex 32`

</details>

> **No manual SQL editing needed:** On first startup, `postgres`, `postgres-cache`, and `postgres-archive` automatically initialize their schemas — and `postgres-archive` automatically registers your S3 bucket from `.env`.

### 3. Start the stack

```bash
docker compose up -d
```

The first start builds the React/Vite dashboard image from `TicketsBot-cloud/dashboard` and pulls the remaining images from `ghcr.io/ticketsbot-cloud/*`.

Check container health with:

```bash
docker compose ps
```

### 4. Expose the 3 public endpoints (Reverse Proxy)

Route three hostnames to your Docker host (see [docs/reverse-proxy.md](./docs/reverse-proxy.md) for copy-paste Caddy, Nginx, and Cloudflare Tunnel configs):

| Subdomain | Container | Local Port | Purpose |
| :--- | :--- | :--- | :--- |
| `dashboard.example.com` | `dashboard` | `5000` | Web dashboard UI |
| `api.example.com` | `api` | `8082` | Dashboard REST API & WebSockets |
| `gateway.example.com` | `http-gateway` | `8080` | Discord Interactions webhook |

### 5. Configure the Discord Developer Portal

Open your application in the [Discord Developer Portal](https://discord.com/developers/applications):

1. **General Information → Interactions Endpoint URL:**
   ```
   https://gateway.example.com/handle/<DISCORD_BOT_CLIENT_ID>
   ```
2. **OAuth2 → Redirects:**
   ```
   https://dashboard.example.com/oauth2/callback
   ```
   *(Must match `${DASHBOARD_URL}/oauth2/callback` exactly — `http://localhost:5000/oauth2/callback` if testing locally.)*
3. **Bot → Privileged Gateway Intents:**
   Enable **Server Members Intent** and **Message Content Intent**.

### 6. Register slash commands

```bash
./scripts/register-commands.sh
```

This reads `DISCORD_BOT_TOKEN` (and optional `ADMIN_GUILD_ID`) from `.env`, builds the registration CLI from `TicketsBot-cloud/worker`, and registers all global (and optional admin) slash commands.

Invite the bot to your Discord server, run `/setup auto`, and log in at your `DASHBOARD_URL`.

---

## Optional Built-In Profiles

Add any combination of these to `COMPOSE_PROFILES` in `.env` (e.g. `COMPOSE_PROFILES=minio,gdpr,cleanup`), then run `docker compose up -d`:

| Profile | Services | What it adds |
| :--- | :--- | :--- |
| `minio` | `minio`, `minio-setup` | Self-hosted S3 storage for transcripts (auto-creates your bucket) |
| `gdpr` | `gdpr-worker` | Backend worker for `/gdpr` data exports and deletions |
| `cleanup` | `data-removal-service`, `clean-up-daemon` | Periodic cleanup of old transcripts and stale cache data |
| `server-counter` | `server-counter`, `stats-channel-updater` | HTTP guild-count API and Discord stats channel updater |

See [docs/addons.md](./docs/addons.md) for configuration details.

---

## Documentation

- [**How It Works (Architecture)**](./docs/architecture.md) — Plain-English explanation + diagram of every container and data path
- [**Reverse Proxy Setup**](./docs/reverse-proxy.md) — Ready-to-use Caddy, Nginx, and Cloudflare Tunnel examples
- [**Optional Profiles (Addons)**](./docs/addons.md) — MinIO, GDPR worker, cleanup daemons, and server counter
- [**FAQ**](./docs/faq.md) — Activating premium features, running SQL queries, tuning logs, S3 options
- [**Troubleshooting**](./docs/troubleshooting.md) — Fixes for common setup, OAuth2, Interactions, and DB errors
- [**Updating & Maintaining**](./docs/updating.md) — Upgrading existing instances and keeping this guide synced with `TicketsBot-cloud`
