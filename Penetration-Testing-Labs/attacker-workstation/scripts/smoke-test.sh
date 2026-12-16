#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

curl --fail --silent --show-error "http://127.0.0.1:${SANDBOX_PORT:-28443}/profiles" | grep -q "T1071.001"
echo "PASS telemetry sandbox returned ATT&CK beacon detection profiles"

docker compose exec -T analyst-workstation curl --fail --silent "http://telemetry-sandbox:8443/healthz" >/dev/null
echo "PASS analyst-workstation reached telemetry-sandbox over sandbox_internal"
