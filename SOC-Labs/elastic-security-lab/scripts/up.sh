#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Elastic Security lab starting. Check status with: docker compose ps"
echo "Kibana URL: http://127.0.0.1:$(grep -E '^KIBANA_PORT=' .env | cut -d= -f2 || echo 15601)"
