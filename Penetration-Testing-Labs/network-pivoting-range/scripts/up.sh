#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "DMZ Gateway: http://127.0.0.1:${DMZ_HTTP_PORT:-28082}"
echo "Internal segments (corp_internal, vault_internal) have zero host ports."
