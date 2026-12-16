#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

os_port="${AD_OS_PORT:-19202}"
col_port="${AD_COLLECTOR_PORT:-15985}"

curl --fail --silent --show-error "http://127.0.0.1:${os_port}/_cluster/health" | grep -qE 'green|yellow'
echo "PASS OpenSearch cluster healthy on 127.0.0.1:${os_port}"

python3 scripts/replay_ad_telemetry.py --endpoint "http://127.0.0.1:${col_port}"
