#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d --build
echo "Telemetry Sandbox: http://127.0.0.1:${SANDBOX_PORT:-28443}/profiles"
echo "Workstation shell: docker compose exec analyst-workstation bash"
