#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"
grep -q 'sid:2000701;' rules/so-local.rules && echo "PASS Security Onion custom Suricata rules"

for req in .env.example .gitignore README.md docker-compose.yml config/edge-proxy.conf rules/so-local.rules; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Security Onion lab validation passed."
