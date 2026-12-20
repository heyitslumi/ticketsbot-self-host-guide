#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_EXAMPLE="$ROOT_DIR/.env.example"
ENV_FILE="$ROOT_DIR/.env"

NON_INTERACTIVE=false
FORCE=false

for arg in "$@"; do
    case "$arg" in
        --non-interactive) NON_INTERACTIVE=true ;;
        --force) FORCE=true ;;
        -h|--help)
            echo "Usage: ./scripts/setup.sh [--non-interactive] [--force]"
            echo "  --non-interactive  Create .env with auto-generated secrets without prompting"
            echo "  --force            Overwrite an existing .env file"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

if [ -f "$ENV_FILE" ] && [ "$FORCE" = false ]; then
    echo "Error: $ENV_FILE already exists. Pass --force to overwrite it." >&2
    exit 1
fi

rand_hex() {
    local bytes="$1"
    if command -v openssl >/dev/null 2>&1; then
        openssl rand -hex "$bytes"
    else
        python3 -c "import secrets; print(secrets.token_hex($bytes))"
    fi
}

rand_b64() {
    local bytes="$1"
    if command -v openssl >/dev/null 2>&1; then
        openssl rand -base64 "$bytes" | tr -d '\n'
    else
        python3 -c "import secrets, base64; print(base64.b64encode(secrets.token_bytes($bytes)).decode())"
    fi
}

set_env() {
    local key="$1"
    local val="$2"
    python3 - "$ENV_FILE" "$key" "$val" <<'PY'
import sys
path, key, val = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, "r", encoding="utf-8").read().splitlines()
out = []
replaced = False
for line in lines:
    if line.startswith(f"{key}="):
        out.append(f"{key}={val}")
        replaced = True
    else:
        out.append(line)
if not replaced:
    out.append(f"{key}={val}")
open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")
PY
}

cp "$ENV_EXAMPLE" "$ENV_FILE"
chmod 600 "$ENV_FILE"

# Auto-generate all required secrets
set_env DATABASE_PASSWORD "$(rand_hex 20)"
set_env CACHE_DATABASE_PASSWORD "$(rand_hex 20)"
set_env ARCHIVE_DATABASE_PASSWORD "$(rand_hex 20)"
set_env REDIS_PASSWORD "$(rand_hex 20)"
set_env JWT_SECRET "$(rand_hex 32)"
set_env WHITELABEL_TOKEN_KEYS "1:$(rand_b64 32)"
set_env WHITELABEL_TOKEN_ACTIVE_KEY_VERSION "1"
set_env ARCHIVER_AES_KEY "$(rand_hex 16)"
set_env ARCHIVER_ADMIN_AUTH_TOKEN "$(rand_hex 32)"

if [ "$NON_INTERACTIVE" = true ]; then
    set_env COMPOSE_PROFILES "minio"
    set_env S3_ENDPOINT "minio:9000"
    set_env S3_ACCESS "ticketsbot"
    set_env S3_SECRET "$(rand_hex 20)"
    set_env S3_ARCHIVE_BUCKET "archive"
    set_env S3_SECURE "false"
    echo "Created $ENV_FILE with auto-generated secrets and built-in MinIO enabled."
    echo "Next: fill in DISCORD_BOT_* and URLs in .env, then run: docker compose up -d"
    exit 0
fi

echo "=== TicketsBot Self-Hosting Setup ==="
echo "All database passwords, Redis password, JWT secret, AES key, and whitelabel keyring have been generated."
echo ""

prompt() {
    local label="$1"
    local default="${2:-}"
    local val=""
    if [ -n "$default" ]; then
        read -r -p "$label [$default]: " val
        echo "${val:-$default}"
    else
        read -r -p "$label: " val
        echo "$val"
    fi
}

echo "--- 1. Discord Bot Credentials (from https://discord.com/developers/applications) ---"
set_env DISCORD_BOT_TOKEN "$(prompt 'Discord Bot Token')"
set_env DISCORD_BOT_CLIENT_ID "$(prompt 'Discord Application / Client ID')"
set_env DISCORD_BOT_PUBLIC_KEY "$(prompt 'Discord Public Key')"
set_env DISCORD_BOT_OAUTH_SECRET "$(prompt 'Discord OAuth2 Client Secret')"
set_env BOT_OWNER_ID "$(prompt 'Your Discord User ID (Bot Owner)')"
set_env ADMIN_GUILD_ID "$(prompt 'Admin Server ID for /admin commands (optional)')"

echo ""
echo "--- 2. Public URLs ---"
DASH_URL="$(prompt 'Dashboard URL' 'http://localhost:5000')"
API_URL_VAL="$(prompt 'API URL' 'http://localhost:8082')"
DEFAULT_WS_URL="${API_URL_VAL/https:\/\//wss://}"
DEFAULT_WS_URL="${DEFAULT_WS_URL/http:\/\//ws://}"
WS_URL_VAL="$(prompt 'WebSocket URL' "$DEFAULT_WS_URL")"

set_env DASHBOARD_URL "${DASH_URL%/}"
set_env API_URL "${API_URL_VAL%/}"
set_env WS_URL "${WS_URL_VAL%/}"

echo ""
echo "--- 3. S3 Storage for Transcripts ---"
USE_MINIO="$(prompt 'Use built-in MinIO container for S3 storage? (y/n)' 'y')"
if [[ "$USE_MINIO" =~ ^[Yy]$ ]]; then
    set_env COMPOSE_PROFILES "minio"
    set_env S3_ENDPOINT "minio:9000"
    set_env S3_ACCESS "ticketsbot"
    set_env S3_SECRET "$(rand_hex 20)"
    set_env S3_ARCHIVE_BUCKET "archive"
    set_env S3_SECURE "false"
    echo "Enabled built-in MinIO (COMPOSE_PROFILES=minio) with auto-generated credentials."
else
    set_env COMPOSE_PROFILES ""
    set_env S3_ENDPOINT "$(prompt 'S3 Endpoint (host:port or domain, e.g. s3.amazonaws.com)')"
    set_env S3_ACCESS "$(prompt 'S3 Access Key')"
    set_env S3_SECRET "$(prompt 'S3 Secret Key')"
    set_env S3_ARCHIVE_BUCKET "$(prompt 'S3 Bucket Name' 'archive')"
    set_env S3_SECURE "$(prompt 'Use HTTPS for S3? (true/false)' 'true')"
fi

echo ""
echo "Saved configuration to $ENV_FILE (permissions 600)."
echo ""
echo "Next steps:"
echo "  1. Start the stack:          docker compose up -d"
echo "  2. In Discord Developer Portal:"
echo "     - Interactions Endpoint:  https://<your-gateway-domain>/handle/<CLIENT_ID>"
echo "     - OAuth2 Redirect URI:    ${DASH_URL%/}/oauth2/callback"
echo "     - Enable Server Members Intent & Message Content Intent"
echo "  3. Register slash commands:  ./scripts/register-commands.sh"
