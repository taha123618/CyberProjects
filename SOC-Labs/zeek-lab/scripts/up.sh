#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Zeek NSM lab running. Victim: http://127.0.0.1:18082 | Logs: $LAB_DIR/logs/"
