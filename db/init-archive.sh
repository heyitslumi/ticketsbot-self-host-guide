#!/usr/bin/env bash
set -euo pipefail

# Schema from https://github.com/TicketsBot-cloud/logarchiver/blob/master/migrations/0001-init-schema.sql
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'EOSQL'
CREATE TABLE IF NOT EXISTS buckets
(
    "id"           uuid PRIMARY KEY      DEFAULT gen_random_uuid(),
    "endpoint_url" VARCHAR(255) NOT NULL,
    "name"         VARCHAR(255) NOT NULL,
    "active"       BOOLEAN      NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS objects
(
    "guild_id"  int8 NOT NULL,
    "ticket_id" int4 NOT NULL,
    "bucket_id" uuid NOT NULL,
    PRIMARY KEY ("guild_id", "ticket_id"),
    FOREIGN KEY ("bucket_id") REFERENCES "buckets" ("id")
);

CREATE INDEX IF NOT EXISTS objects_guid_id_idx ON objects ("guild_id");
EOSQL

# Automatically register the default S3 bucket from .env so users never have to edit SQL manually.
if [ -n "${S3_ENDPOINT:-}" ] && [ -n "${S3_ARCHIVE_BUCKET:-}" ]; then
    ENDPOINT_URL="$S3_ENDPOINT"
    case "$ENDPOINT_URL" in
        http://*|https://*) ;;
        *)
            if [ "${S3_SECURE:-true}" = "false" ]; then
                ENDPOINT_URL="http://${ENDPOINT_URL}"
            else
                ENDPOINT_URL="https://${ENDPOINT_URL}"
            fi
            ;;
    esac

    psql -v ON_ERROR_STOP=1 \
        --username "$POSTGRES_USER" \
        --dbname "$POSTGRES_DB" \
        --set=endpoint_url="$ENDPOINT_URL" \
        --set=bucket_name="$S3_ARCHIVE_BUCKET" <<'EOSQL'
INSERT INTO buckets (id, endpoint_url, name, active)
VALUES ('b77cc1a0-91ec-4d64-bb6d-21717737ea3c', :'endpoint_url', :'bucket_name', TRUE)
ON CONFLICT (id) DO UPDATE
SET endpoint_url = EXCLUDED.endpoint_url,
    name         = EXCLUDED.name,
    active       = TRUE;
EOSQL
    echo "[init-archive] Registered active S3 bucket '${S3_ARCHIVE_BUCKET}' at '${ENDPOINT_URL}'."
else
    echo "[init-archive] WARNING: S3_ENDPOINT or S3_ARCHIVE_BUCKET is unset; skipping default bucket creation."
fi
