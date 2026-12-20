# Frequently Asked Questions

## 1. What hardware do I need?

- **CPU:** x86_64 with **AVX2** support. Upstream `ghcr.io/ticketsbot-cloud/*` images do not support ARM64 out of the box (you would need to compile them from source for ARM).
- **RAM:** ~500 MB peak on startup, ~1.5 GB in steady usage. A 2–4 GB VPS is comfortable for small to medium deployments.

## 2. How do I activate premium features on my self-hosted bot?

1. Register admin commands by setting `ADMIN_GUILD_ID` in `.env` and running `./scripts/register-commands.sh`.
2. Insert a SKU into the main `postgres` database (replace the UUID if you want your own):
   ```bash
   docker compose exec postgres psql -U postgres -d ticketsbot -c "
   INSERT INTO skus (id, label, type)
   VALUES ('a924e567-bc50-4bf9-bd8f-9fb6bf91f374', 'Premium Monthly', 'subscription')
   ON CONFLICT (id) DO NOTHING;

   INSERT INTO subscription_skus (sku_id, tier, priority)
   VALUES ('a924e567-bc50-4bf9-bd8f-9fb6bf91f374', 'premium', 0)
   ON CONFLICT (sku_id) DO NOTHING;
   "
   ```
3. In your admin guild, run:
   ```text
   /admin genpremium sku:a924e567-bc50-4bf9-bd8f-9fb6bf91f374 length:99999
   ```
4. The bot will DM you a giveaway key. In the server where you want premium, run `/premium`, choose **Giveaway Key**, and paste the key.

## 3. How do I add extra bot admins / staff?

Set your own Discord User ID in `BOT_OWNER_ID` in `.env`. To grant additional users admin or helper access, insert them into the `bot_staff` table:

```bash
docker compose exec postgres psql -U postgres -d ticketsbot -c "
INSERT INTO bot_staff (user_id, tier, global_view)
VALUES (<DISCORD_USER_ID>, 'admin', true)
ON CONFLICT (user_id) DO UPDATE SET tier = EXCLUDED.tier, global_view = EXCLUDED.global_view;
"
```

## 4. How do I run SQL commands inside the database containers?

Open an interactive `psql` session (or append `-c "YOUR SQL"`):

```bash
# Main bot database
docker compose exec postgres psql -U postgres -d ticketsbot

# Cache database
docker compose exec postgres-cache psql -U postgres -d botcache

# Archive database
docker compose exec postgres-archive psql -U postgres -d archive
```

To connect with a GUI client (pgAdmin, DBeaver, DataGrip), uncomment the `ports:` section for the database in [`docker-compose.yaml`](../docker-compose.yaml) and restart it.

## 5. How do I change the branding?

Edit the branding variables in `.env` (`POWERED_BY`, `ICON_URL`, `LANDING_PAGE_URL`, `DOCS_URL`, `DISCORD_SUPPORT_SERVER_INVITE`, `VOTE_URL`, and `EMOJI_*`), then restart the stack and rebuild the dashboard:

```bash
docker compose up -d --build dashboard
docker compose up -d
```

## 6. How do I adjust log verbosity?

Set `RUST_LOG` in `.env` (`error`, `warn`, `info`, `debug`, `trace`; default is `info`) for `http-gateway`, `sharder-main`, and `cachesync`, then run `docker compose up -d`.

## 7. Can I run without S3 / MinIO?

Not recommended — closing a ticket fails if "Store Ticket Transcripts" is enabled and no active S3 bucket exists. The easiest self-contained option is enabling the built-in MinIO profile (`COMPOSE_PROFILES=minio` in `.env`).

If you really want to disable transcripts completely:
1. Remove the `logarchiver` and `postgres-archive` services from [`docker-compose.yaml`](../docker-compose.yaml).
2. Remove `WORKER_ARCHIVER_URL` / `WORKER_ARCHIVER_AES_KEY` from `x-worker-env` and `LOG_ARCHIVER_URL` / `LOG_AES_KEY` from `api`.
3. Disable **Store Ticket Transcripts** on every panel in the dashboard.
