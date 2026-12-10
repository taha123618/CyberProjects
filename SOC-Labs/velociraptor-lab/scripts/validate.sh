#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"
grep -q 'Custom.Linux.Detection.CronAndTmpHunt' artifacts/Custom.Linux.Detection.CronAndTmpHunt.yaml && echo "PASS VQL artifact definition"

for req in .env.example .gitignore README.md docker-compose.yml artifacts/Custom.Linux.Detection.CronAndTmpHunt.yaml; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Velociraptor lab validation passed."
