# Self Hosting Tickets Bot

This is a guide to self host the [Tickets bot](https://discord.com/users/508391840525975553). Which was [announced to sunset on the 5th of March 2025](https://discord.com/channels/508392876359680000/508410703439462400/1325516916995129445) in [their support server](https://discord.gg/XX2TxVCq6g). This guide will help you set up the bot on your own machine using Docker. **This is not an official guide and I will not provide support.** 
<sup>now also with translations into: [German](README_DE.md), [Polish](README_PL.md) and [Dutch](README_NL.md)</sup>
## Pre-requisites

- You must have knowledge of how to use, deploy and run containers (specifically Docker)
- You must have an idea of how to use a terminal
- You should have a basic understanding of GoLang, Rust, and React/TypeScript
- You should have a basic understanding of how to use a database (specifically PostgreSQL)

## How does the bot work?

TicketsBot is split into small single-purpose services backed by PostgreSQL, Redis, and S3-compatible storage (such as MinIO). All services are built from the [`TicketsBot-cloud`](https://github.com/orgs/TicketsBot-cloud/repositories) repositories.

```mermaid
flowchart LR
    User(["Discord User / Browser"])
    Discord["Discord API & Gateway"]
    Proxy["Reverse Proxy (Nginx / Caddy / Traefik)"]
    S3[("S3 / MinIO")]

    subgraph Ingress["Public Ingress"]
        Dash["dashboard (React / Vite)"]
        API["api (Go)"]
        HTTPGW["http-gateway (Rust)"]
    end

    subgraph Core["Bot Workers & Sharding"]
        Sharder["sharder-main (Rust)"]
        CacheSync["cachesync (Rust)"]
        WorkerInt["worker-interactions (Go)"]
        WorkerGW["worker-gateway (Go)"]
        HTTPProxy["http-proxy"]
    end

    subgraph Daemons["Transcripts & Background Daemons"]
        Archiver["logarchiver"]
        Replica["discord-chat-replica"]
        AutoClose["autoclosedaemon"]
        CatUpdate["category-update-producer"]
        StatsD["statsd"]
    end

    subgraph Data["Data Layer"]
        PG[("postgres (ticketsbot)")]
        PGCache[("postgres-cache (botcache)")]
        PGArchive[("postgres-archive (archive)")]
        Redis[("redis (streams & queues)")]
    end

    User --> Proxy
    Proxy -->|"dashboard.example.com"| Dash
    Proxy -->|"api.example.com"| API
    Discord -->|"Interactions POST /handle/:botId"| Proxy
    Proxy -->|"gateway.example.com"| HTTPGW

    HTTPGW --> WorkerInt
    WorkerInt --> HTTPProxy --> Discord
    WorkerInt --> PG
    WorkerInt --> PGCache
    WorkerInt --> Redis
    WorkerInt --> Archiver
    WorkerInt -.-> StatsD

    Discord <-->|"Gateway WebSocket"| Sharder
    Sharder -->|"stream:gateway-events"| Redis
    Redis --> CacheSync --> PGCache
    Redis --> WorkerGW
    WorkerGW --> HTTPProxy
    WorkerGW --> PG
    WorkerGW --> PGCache
    WorkerGW -.-> StatsD

    API --> PG
    API --> PGCache
    API --> Redis
    API --> HTTPProxy
    API --> Archiver
    API --> Replica

    Archiver --> S3
    Archiver --> PGArchive

    AutoClose --> PG
    AutoClose --> PGCache
    AutoClose --> Redis
    CatUpdate --> PG
    CatUpdate --> Redis
```

- **Slash commands, buttons & modals:** Discord sends an HTTPS POST to `http-gateway`, which verifies the Ed25519 signature and forwards it to `worker-interactions`. The worker runs ticket logic against `postgres`, `postgres-cache`, and `redis`, sends Discord REST calls through `http-proxy` (centralized rate-limit handling), and archives closed tickets via `logarchiver` → S3 + `postgres-archive`.
- **Live Discord events:** `sharder-main` holds the Gateway WebSocket connection to Discord and writes events into the `stream:gateway-events` Redis Stream. `cachesync` consumes that stream to keep `postgres-cache` up to date, and `worker-gateway` consumes it to react to messages, deleted channels, and member leaves.
- **Web dashboard:** `dashboard` serves the static React/Vite frontend, which talks to `api` (Discord OAuth2 at `/oauth2/callback`, CRUD endpoints, WebSockets). To render transcripts, `api` fetches encrypted logs from `logarchiver` and renders them via `discord-chat-replica`.
- **Background daemons:** `autoclosedaemon` sweeps inactive tickets on a timer (`SWEEP_TIME`) and queues close jobs in `redis`; `category-update-producer` watches `category_update_queue` in `postgres` and dispatches category moves via `redis`; `statsd` collects worker metrics.

## Setup

1. Open a terminal in the folder you want to install the bot in. (Or create a folder and open a terminal in that folder)
2. Clone this repository into that folder (`git clone https://github.com/DanPlayz0/ticketsbot-self-host-guide.git .`)
   - The `.` at the end is important as it clones the repository into the current folder
3. Create an `.env` file by copying the provided `.env.example` file.

   - `DISCORD_BOT_TOKEN`: your bot token (e.g. `OTAyMzYyNTAxMDg4NDM2MjI0.YXdUkQ.TqZm7gNV2juZHXIvLdSvaAHKQCzLxgu9`)
   - `DISCORD_BOT_CLIENT_ID`: your bot's client ID (e.g. `508391840525975553`)
   - `DISCORD_BOT_OAUTH_SECRET`: your bot's client secret (e.g. `AAlRmln88YpOr8H8j1VvFuidKLJxg9rM`)
   - `DISCORD_BOT_PUBLIC_KEY`: your bot's public key (e.g. `fcd10216ebbc818d7ef1408a5c3c5702225b929b53b0a265b82e82b96a9a8358`)
   - `BOT_OWNER_ID`: a single Discord user ID for the bot owner (e.g. `209796601357533184`; additional staff/admins can be added via the `bot_staff` table)
   - `DISCORD_SUPPORT_SERVER_INVITE`: the invite link to your support server (e.g. `https://discord.gg/ticketsbot`)
   - `DASHBOARD_URL`: the URL of your dashboard (e.g. `http://localhost:5000`)
   - `LANDING_PAGE_URL`: the URL of your landing page (e.g. `https://tickets.bot`)
   - `API_URL`: the URL of your API (e.g. `http://localhost:8082`)
   - `WS_URL`: the WebSocket URL of your API (e.g. `ws://localhost:8082`, or `wss://api.example.com` behind HTTPS)
   - `DATABASE_HOST`: your PostgreSQL host (e.g. `postgres:5432`)
   - `DATABASE_PASSWORD`: your PostgreSQL password (e.g. `password`)
   - `CACHE_DATABASE_HOST`: your cache database host (e.g. `postgres-cache:5432`)
   - `CACHE_DATABASE_PASSWORD`: your cache database password (e.g. `password`)
   - `WHITELABEL_TOKEN_KEYS`: required 32-byte AES keyring for encrypting whitelabel bot tokens at rest (`1:<base64 of 32 bytes>`)
     - Bash: `echo "1:$(openssl rand -base64 32)"`
   - `S3_ENDPOINT`: the endpoint of your S3 bucket (e.g. `minio:9000`)
   - `S3_ACCESS`: the access key of your S3 bucket (e.g. `AbCdEfFgHiJkLmNoPqRsTuVwXyZ`)
   - `S3_SECRET`: the secret key of your S3 bucket (e.g. `AbCdEfFgHiJkLmNoPqRsTuVwXyZ`)
   - `ARCHIVER_AES_KEY`: your AES-128 key (e.g. `randomstring`)
     - Bash: `openssl rand -hex 16`
     - NodeJS: `node -e "console.log(require('crypto').randomBytes(16).toString('hex'))"`
   - `ARCHIVER_ADMIN_AUTH_TOKEN`: your archiver admin auth token (e.g. `randomstring`)
   - `SENTRY_DSN`: your Sentry DSN (e.g. `https://examplePublicKey@o0.ingest.sentry.io/0`)

4. Replace the placeholders in the following command and paste it at the bottom of `sql-migrations/0-init-archive.sql`. There are 2 placeholders in the command, `${S3_ARCHIVE_BUCKET}` and `${S3_ENDPOINT}`. Replace them with your bucket name and S3 endpoint respectively. You can also just edit the `sql-migrations/0-init-archive.sql` file too, you just have to uncomment it (by removing the `--` at the start of the line) and replace variables there.

   ```sql
   INSERT INTO buckets (id, endpoint_url, name, active) VALUES ('b77cc1a0-91ec-4d64-bb6d-21717737ea3c', 'https://${S3_ENDPOINT}', '${S3_ARCHIVE_BUCKET}', TRUE);
   ```

5. Run `docker compose up -d` to pull the images and start the bot.
6. Configure the Discord bot. ([see below](#discord-bot-configuration))
7. Register the slash commands ([see below](#registering-the-slash-commands-using-docker-recommended))

## Discord Bot Configuration

As this bot is self-hosted, you will need to configure the bot yourself. Here are the steps to configure the bot:

1. Go to the [Discord Developer Portal](https://discord.com/developers/applications)
2. Click on the application you created for the bot
3. Set the `Interactions Endpoint URL` to `${HTTP_GATEWAY}/handle/${DISCORD_BOT_CLIENT_ID}`
   - Replace `${HTTP_GATEWAY}` with the URL of your HTTP Gateway (e.g. `https://gateway.example.com`, you must have a [publicly accessible URL](./wiki/faq.md#6-i-want-anyone-to-be-able-to-use-the-dashboard-how-do-i-do-that) not localhost)
   - Replace `${DISCORD_BOT_CLIENT_ID}` with your bot's application/client ID (e.g. `508391840525975553`)
4. Go to the OAuth2 tab
5. Add the redirect URL `${DASHBOARD_URL}/oauth2/callback` to the OAuth2 redirect URIs
   - Replace `${DASHBOARD_URL}` with the URL of your dashboard (e.g. `http://localhost:5000`, make sure this matches what you set in the [Setup](#setup) section)
6. Go to the Bot tab
7. Enable the `Server Members Intent` and `Message Content Intent` toggles

## Registering the slash commands using Docker (Recommended)

1. Build the register commands cli utility using `docker build -t ticketsbot/registercommands -f commands.Dockerfile .`
   - Get help by running `docker run --rm ticketsbot/registercommands --help`
2. Register the commands
   - Global commands only: `docker run --rm ticketsbot/registercommands --token=your_bot_token`
   - Global & Admin commands by running `docker run --rm ticketsbot/registercommands --token=your_bot_token --admin-guild=your_admin_guild_id`

## Additional Services

You can find additional containers with installation guides here: [Addons](/addons/README.md)

## Frequently Asked Questions

For frequently asked questions, please refer to the [FAQ](./wiki/faq.md) document.

- [#1 What can I host this on?](./wiki/faq.md#1-what-can-i-host-this-on)
- [#2 What are the system requirements?](./wiki/faq.md#2-what-are-the-system-requirements)
- [#3 Can I turn off the logging?](./wiki/faq.md#3-can-i-turn-off-the-logging)
- [#4 How do I update the bot?](./wiki/faq.md#4-how-do-i-update-the-bot)
- [#5 How do I get rid of the `ticketsbot.net` branding?](./wiki/faq.md#5-how-do-i-get-rid-of-the-ticketsbotnet-branding)
- [#6 I want anyone to be able to use the dashboard, how do I do that?](./wiki/faq.md#6-i-want-anyone-to-be-able-to-use-the-dashboard-how-do-i-do-that)
- [#7 This requires S3, can I host this without S3? (NOT recommended)](./wiki/faq.md#7-this-requires-s3-can-i-host-this-without-s3-not-recommended)
- [#8 How do I activate premium features?](./wiki/faq.md#8-how-do-i-activate-premium-features)
- [#9 How do I run the sql commands inside the database containers?](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers)
- [#10 How do I import data from ticketsbot.net?](./wiki/faq.md#10-how-do-i-import-data-from-ticketsbotnet)

## Common Issues

For common issues, please refer to the [Common Issues](./wiki/common-issues.md) document.

- [#1 There's an error. (`no active bucket`)](./wiki/common-issues.md#1-theres-an-error-no-active-bucket)
- [#2 I got an error while setting the interactions url. (`The specified interactions endpoint url could not be verified.`)](./wiki/common-issues.md#2-i-got-an-error-while-setting-the-interactions-url-the-specified-interactions-endpoint-url-could-not-be-verified)
- [#3 Invalid OAuth2 redirect_uri](./wiki/common-issues.md#3-invalid-oauth2-redirect_uri)
- [#4 ERROR: column "last_seen" of relation does not exist](./wiki/common-issues.md#4-error-column-last_seen-of-relation-does-not-exist)
- [#5 I can't login to the dashboard. Every time I try to login, it loops/redirects me back to the login page](./wiki/common-issues.md#5-i-cant-login-to-the-dashboard-every-time-i-try-to-login-it-loopsredirects-me-back-to-the-login-page)
- [#6 When I run a command, I get an error](./wiki/common-issues.md#6-when-i-run-a-command-i-get-an-error)
- [#7 ERROR: relation "import_logs" does not exist](./wiki/common-issues.md#7-error-relation-import_logs-does-not-exist)
- [#7 Failed to get import runs: An internal server error occurred](./wiki/common-issues.md#7-error-relation-import_logs-does-not-exist)
- [#8 ERROR: relation "panel_here_mentions" does not exist](./wiki/common-issues.md#8-error-relation-panel_here_mentions-does-not-exist)
- [#8 Error: Failed to load panels: An internal server error occurred](./wiki/common-issues.md#8-error-relation-panel_here_mentions-does-not-exist)
- [#8 Ticket Panels in dashboard gives me an internal server error](./wiki/common-issues.md#8-error-relation-panel_here_mentions-does-not-exist)
- [#9 Exited with code 132](./wiki/common-issues.md#9-exited-with-code-132)
- [#9 CPU does not support AVX2](./wiki/common-issues.md#9-exited-with-code-132)
- [#10 The database was created using collation version 2.36, but the operating system provides version 2.41](./wiki/common-issues.md#10-the-database-was-created-using-collation-version-236-but-the-operating-system-provides-version-241)
- [#10 The database was created using collation version 2.xx, but the operating system provides version 2.xx](./wiki/common-issues.md#10-the-database-was-created-using-collation-version-236-but-the-operating-system-provides-version-241)

## Migrations

If you have previously setup the bot and want to update to the latest version, you will need to run the following based on when you set this up. (Sorted newest first)

- If your repo was missing `sql-migrations/15-2026-updates.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this. Also update your `.env` (set `WHITELABEL_TOKEN_KEYS`, `WS_URL`, and `BOT_OWNER_ID`), rebuild the `dashboard` container (`docker compose build dashboard`), and update your Discord OAuth2 Redirect URI to `${DASHBOARD_URL}/oauth2/callback`.
- If your repo was missing `sql-migrations/14-even-more-features.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/13-so-many-features.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/12-panel-support-hours-timezone.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/11-per-panel-threads.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/10-form-input-api-fields`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/9-gdpr-logs.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/8-per-panel-transcripts.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/7-panel-support-hours.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/6-form-inputs.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- Before [Guide PR#30](https://github.com/DanPlayz0/ticketsbot-self-host-guide/pull/30) (aka missing `sql-migrations/5-modal-labels.sql`), run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo was missing `sql-migrations/4-ticket-counters.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- If your repo did not have the `sql-migrations/` folder. Pull the latest changes then make sure to update the `sql-migrations/0-init-archive.sql` file with your changes from the original `init-archive.sql` file.
- If your repo did not have `delete-mentions.sql`, run it within the `postgres` container, see [FAQ #9](./wiki/faq.md#9-how-do-i-run-the-sql-commands-inside-the-database-containers) for how to do this.
- Before [Guide PR#15](https://github.com/DanPlayz0/ticketsbot-self-host-guide/pull/15) (aka missing `panel-here-mentions.sql`), use [Common Issue #8](./wiki/common-issues.md#8-error-relation-panel_here_mentions-does-not-exist)
- Before [Guide PR#14](https://github.com/DanPlayz0/ticketsbot-self-host-guide/pull/14) (aka missing `init-support-import.sql`), use [Common Issue #7](./wiki/common-issues.md#7-error-relation-import_logs-does-not-exist)
- Before [Guide PR#9](https://github.com/DanPlayz0/ticketsbot-self-host-guide/pull/9), use [Common Issue #4](./wiki/common-issues.md#4-error-column-last_seen-of-relation-does-not-exist)
