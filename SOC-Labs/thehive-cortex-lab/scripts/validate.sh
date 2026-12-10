#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/create-sample-alert.py && echo "PASS py_compile scripts/create-sample-alert.py"
docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

for req in .env.example .gitignore README.md docker-compose.yml config/cortex.conf config/thehive.conf scripts/create-sample-alert.py; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "TheHive & Cortex lab validation passed."
