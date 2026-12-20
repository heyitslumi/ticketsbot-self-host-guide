#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

python3 - "$ROOT_DIR/docker-compose.yaml" <<'PY'
import json
import re
import sys
import urllib.request

compose_text = open(sys.argv[1], "r", encoding="utf-8").read()

# Map compose image repo name -> (GitHub repo, default branch)
SERVICES = [
    ("worker",                   "worker",                   "master"),
    ("api",                      "dashboard",                "master"),
    ("http-gateway",             "tickets.rs",               "master"),
    ("main-sharder",             "tickets.rs",               "master"),
    ("cache-sync-service",       "tickets.rs",               "master"),
    ("server-counter",           "tickets.rs",               "master"),
    ("logarchiver",              "logarchiver",              "master"),
    ("autoclosedaemon",          "autoclosedaemon",          "master"),
    ("discord-chat-replica",     "discord-chat-replica",     "master"),
    ("category-update-producer", "category-update-producer", "main"),
    ("gdpr-worker",              "gdpr-worker",              "main"),
    ("cleanupdaemon",            "cleanupdaemon",            "master"),
    ("data-removal-service",     "data-removal-service",     "main"),
]

def gh_json(path):
    req = urllib.request.Request(
        f"https://api.github.com/{path}",
        headers={"User-Agent": "ticketsbot-self-host-guide-update-checker"},
    )
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.loads(r.read())

def ghcr_has_tag(image, tag):
    tok_url = f"https://ghcr.io/token?service=ghcr.io&scope=repository:ticketsbot-cloud/{image}:pull"
    try:
        with urllib.request.urlopen(tok_url, timeout=10) as r:
            token = json.loads(r.read())["token"]
        man_url = f"https://ghcr.io/v2/ticketsbot-cloud/{image}/manifests/{tag}"
        req = urllib.request.Request(
            man_url,
            headers={
                "Authorization": f"Bearer {token}",
                "Accept": (
                    "application/vnd.oci.image.index.v1+json, "
                    "application/vnd.docker.distribution.manifest.list.v2+json, "
                    "application/vnd.docker.distribution.manifest.v2+json, "
                    "application/vnd.oci.image.manifest.v1+json"
                ),
            },
        )
        with urllib.request.urlopen(req, timeout=10) as r:
            return r.status == 200
    except Exception:
        return False

head_cache = {}
print(f"{'IMAGE':26s} {'PINNED':10s} {'UPSTREAM':10s} {'DATE':10s}  STATUS")
print("-" * 82)

for image, repo, branch in SERVICES:
    m = re.search(rf"ghcr\.io/ticketsbot-cloud/{re.escape(image)}:([0-9a-f]{{40}})", compose_text)
    pinned = m.group(1) if m else "unknown"

    if repo not in head_cache:
        commit = gh_json(f"repos/TicketsBot-cloud/{repo}/commits?sha={branch}&per_page=1")[0]
        head_cache[repo] = (
            commit["sha"],
            commit["commit"]["committer"]["date"][:10],
            commit["commit"]["message"].splitlines()[0],
        )

    latest_sha, latest_date, latest_msg = head_cache[repo]
    if pinned == latest_sha:
        status = "UP TO DATE"
    else:
        has_img = ghcr_has_tag(image, latest_sha)
        if has_img:
            status = f"UPDATE AVAILABLE (GHCR ready) - {latest_msg[:36]}"
        else:
            status = f"HEAD has no GHCR tag yet - {latest_msg[:36]}"

    print(f"{image:26s} {pinned[:10]:10s} {latest_sha[:10]:10s} {latest_date:10s}  {status}")

print("\nRecent TicketsBot-cloud/database commits (check for new SQL migrations):")
db_commits = gh_json("repos/TicketsBot-cloud/database/commits?sha=master&per_page=5")
for c in db_commits:
    print(f"  {c['sha'][:10]}  {c['commit']['committer']['date'][:10]}  {c['commit']['message'].splitlines()[0]}")
PY
