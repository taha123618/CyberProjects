#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "AD Telemetry Dashboards: http://127.0.0.1:${AD_DASH_PORT:-15602}"
echo "Fluent Bit Collector:    http://127.0.0.1:${AD_COLLECTOR_PORT:-15985}"
