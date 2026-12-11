#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

for req in .env.example .gitignore README.md docker-compose.yml config/cowrie.cfg config/userdb.txt config/edge-proxy.conf scripts/setup.sh scripts/up.sh scripts/down.sh scripts/validate.sh; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Honeypot lab validation passed."
