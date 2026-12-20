# Architecture — How TicketsBot Works

Instead of one monolithic bot process, TicketsBot is split into small single-purpose services backed by **PostgreSQL**, **Redis**, and **S3-compatible storage**. Every bot container comes from the [`TicketsBot-cloud`](https://github.com/orgs/TicketsBot-cloud/repositories) GitHub organization.

## Overview Diagram

```mermaid
flowchart LR
    User(["Discord User / Browser"])
    Discord["Discord API & Gateway"]
    Proxy["Reverse Proxy (Caddy / Nginx / CF Tunnel)"]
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
    Discord -->|"POST /handle/:botId"| Proxy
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

## The 4 Data Flows

### 1. Slash commands, buttons & modals (active user actions)
1. A user runs `/open`, clicks a panel button, or submits a modal in Discord.
2. Discord sends an HTTPS POST to `gateway.example.com/handle/<botId>` → **`http-gateway`**.
3. **`http-gateway`** verifies Discord's Ed25519 signature using `DISCORD_BOT_PUBLIC_KEY` and forwards the interaction to **`worker-interactions`**.
4. **`worker-interactions`** executes the bot logic (reading/writing **`postgres`**, **`postgres-cache`**, **`redis`**) and sends all Discord REST calls through **`http-proxy`** so rate limits are coordinated in one place.
5. When a ticket closes with transcripts enabled, **`worker-interactions`** sends the message history to **`logarchiver`**, which encrypts it with `ARCHIVER_AES_KEY`, uploads it to **S3 / MinIO**, and records the reference in **`postgres-archive`**.

### 2. Live Discord events (messages, member leaves, channel deletes)
1. **`sharder-main`** maintains the persistent WebSocket connection to the Discord Gateway.
2. Incoming events are written to the **`stream:gateway-events`** Redis Stream inside **`redis`** *(older versions of TicketsBot used Kafka for this; Kafka is no longer needed)*.
3. Two services read from that stream:
   - **`cachesync`** keeps **`postgres-cache`** updated with guilds, channels, roles, users, and members so every service shares a single cache.
   - **`worker-gateway`** reacts to live events (tracking ticket activity/message counts, cleaning up deleted ticket channels, auto-closing on member leave).

### 3. Web Dashboard
1. **`dashboard`** serves the compiled React/Vite frontend (built locally via [`docker/dashboard.Dockerfile`](../docker/dashboard.Dockerfile) because your URLs and bot ID are compiled into the static bundle).
2. The browser connects to **`api`** (REST + WebSockets) and logs in via Discord OAuth2 (`/oauth2/callback`).
3. To view a transcript, **`api`** retrieves the decrypted transcript from **`logarchiver`** and asks **`discord-chat-replica`** to render it as Discord-style HTML.

### 4. Background daemons
- **`autoclosedaemon`**: Wakes up every `SWEEP_TIME` minutes, queries `postgres` for inactive tickets, and queues close jobs in **`redis`** for workers to run.
- **`category-update-producer`**: Polls `category_update_queue` in `postgres` and pushes channel category moves to **`redis`**.
- **`statsd`**: Collects internal runtime metrics emitted by the workers.

---

## Service Reference

| Container | Upstream Repo | Language | Exposed Port | Role |
| :--- | :--- | :--- | :--- | :--- |
| `postgres` | [`TicketsBot-cloud/database`](https://github.com/TicketsBot-cloud/database) | PostgreSQL 15 | — *(5433 opt)* | Main bot database (`ticketsbot`) |
| `postgres-cache` | [`TicketsBot-cloud/gdl`](https://github.com/TicketsBot-cloud/gdl) | PostgreSQL 15 | — *(5434 opt)* | Shared Discord entity cache (`botcache`) |
| `postgres-archive` | [`TicketsBot-cloud/logarchiver`](https://github.com/TicketsBot-cloud/logarchiver) | PostgreSQL 15 | — *(5435 opt)* | Transcript bucket & object index (`archive`) |
| `redis` | — | Redis 7 | — *(6479 opt)* | Event streams (`stream:gateway-events`), queues, rate limits |
| `http-proxy` | `rxdn/http-proxy` | Rust | — | Centralized Discord REST API rate-limit proxy |
| `statsd` | `statsd/statsd` | Node.js | — | Metrics sink for workers |
| `http-gateway` | [`TicketsBot-cloud/tickets.rs`](https://github.com/TicketsBot-cloud/tickets.rs) | Rust | `8080` → `4000` | Discord HTTP Interactions receiver & verifier |
| `sharder-main` | [`TicketsBot-cloud/tickets.rs`](https://github.com/TicketsBot-cloud/tickets.rs) | Rust | `8092` → `8091` | Discord Gateway WebSocket sharder |
| `cachesync` | [`TicketsBot-cloud/tickets.rs`](https://github.com/TicketsBot-cloud/tickets.rs) | Rust | — | Syncs Redis gateway stream into `postgres-cache` |
| `worker-interactions` | [`TicketsBot-cloud/worker`](https://github.com/TicketsBot-cloud/worker) | Go | — | Handles slash commands, buttons, select menus, modals |
| `worker-gateway` | [`TicketsBot-cloud/worker`](https://github.com/TicketsBot-cloud/worker) | Go | — | Handles passive Gateway events from Redis |
| `api` | [`TicketsBot-cloud/dashboard`](https://github.com/TicketsBot-cloud/dashboard) | Go | `8082` → `8081` | Dashboard REST & WebSocket backend |
| `dashboard` | [`TicketsBot-cloud/dashboard`](https://github.com/TicketsBot-cloud/dashboard) | React / Vite | `5000` → `5000` | Dashboard static web frontend |
| `logarchiver` | [`TicketsBot-cloud/logarchiver`](https://github.com/TicketsBot-cloud/logarchiver) | Go | — | Encrypts/decrypts transcripts to & from S3 |
| `discord-chat-replica` | [`TicketsBot-cloud/discord-chat-replica`](https://github.com/TicketsBot-cloud/discord-chat-replica) | Node.js | — | Renders transcripts into HTML |
| `autoclosedaemon` | [`TicketsBot-cloud/autoclosedaemon`](https://github.com/TicketsBot-cloud/autoclosedaemon) | Go | — | Queues inactive tickets for auto-close |
| `category-update-producer` | [`TicketsBot-cloud/category-update-producer`](https://github.com/TicketsBot-cloud/category-update-producer) | Go | — | Queues pending ticket channel category updates |
