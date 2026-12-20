#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"

get_env() {
    local key="$1"
    [ -f "$ENV_FILE" ] || return 0
    python3 - "$ENV_FILE" "$key" <<'PY'
import sys
path, key = sys.argv[1], sys.argv[2]
for line in open(path, "r", encoding="utf-8"):
    line = line.strip()
    if not line or line.startswith("#") or "=" not in line:
        continue
    k, v = line.split("=", 1)
    if k.strip() == key:
        v = v.strip()
        if len(v) >= 2 and v[0] == v[-1] and v[0] in ("'", '"'):
            v = v[1:-1]
        print(v)
        break
PY
}

TOKEN="$(get_env DISCORD_BOT_TOKEN)"
ADMIN_GUILD="$(get_env ADMIN_GUILD_ID)"
EXTRA_ARGS=()

while [ $# -gt 0 ]; do
    case "$1" in
        --token=*) TOKEN="${1#*=}" ;;
        --token) TOKEN="$2"; shift ;;
        --admin-guild=*) ADMIN_GUILD="${1#*=}" ;;
        --admin-guild) ADMIN_GUILD="$2"; shift ;;
        -h|--help)
            echo "Usage: ./scripts/register-commands.sh [--token TOKEN] [--admin-guild GUILD_ID] [extra flags...]"
            echo "Reads DISCORD_BOT_TOKEN and optional ADMIN_GUILD_ID from .env by default."
            exit 0
            ;;
        *) EXTRA_ARGS+=("$1") ;;
    esac
    shift
done

if [ -z "$TOKEN" ]; then
    echo "Error: DISCORD_BOT_TOKEN is not set in .env and no --token was provided." >&2
    exit 1
fi

echo "Building ticketsbot/registercommands from docker/commands.Dockerfile..."
docker build -t ticketsbot/registercommands -f "$ROOT_DIR/docker/commands.Dockerfile" "$ROOT_DIR"

CMD_ARGS=("--token=$TOKEN")
if [ -n "$ADMIN_GUILD" ]; then
    CMD_ARGS+=("--admin-guild=$ADMIN_GUILD")
fi
if [ ${#EXTRA_ARGS[@]} -gt 0 ]; then
    CMD_ARGS+=("${EXTRA_ARGS[@]}")
fi

echo "Registering Discord slash commands..."
docker run --rm ticketsbot/registercommands "${CMD_ARGS[@]}"
echo "Done!"
