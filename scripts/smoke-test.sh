#!/usr/bin/env bash
set -euo pipefail

LAB="${1:-suricata-lab}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/SOC-Labs/$LAB"

[ -d "$DIR" ] || { echo "Lab not found: $LAB"; exit 1; }
cd "$DIR"

bash scripts/validate.sh
bash scripts/up.sh

# Best-effort health check: wait for containers to be running.
for i in $(seq 1 30); do
  if docker compose ps --services --filter "status=running" | grep -q .; then
    echo "Smoke test passed for $LAB"
    bash scripts/down.sh
    exit 0
  fi
  sleep 2
done

echo "Smoke test failed for $LAB"
bash scripts/down.sh || true
exit 1
