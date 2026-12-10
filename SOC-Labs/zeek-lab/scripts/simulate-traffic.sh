#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" != "--yes" || "${ZEEK_LAB_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]]; then
  echo "Usage: ZEEK_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-traffic.sh --yes" >&2
  exit 1
fi

echo "[1/3] Cleartext HTTP Basic Auth over plaintext HTTP"
docker exec zeek-lab-traffic curl -s -o /dev/null -u "labuser:LabOnlyDummyPass!" "http://victim-web/" || true
echo "[2/3] Scanner User-Agent probe"
docker exec zeek-lab-traffic curl -s -o /dev/null -A "zeek-lab-scanner/2.0" "http://victim-web/admin" || true
echo "[3/3] Periodic HTTP beacon simulation (4 check-ins)"
for i in 1 2 3 4; do
  docker exec zeek-lab-traffic curl -s -o /dev/null "http://victim-web/beacon/checkin?seq=${i}" || true
  sleep 1
done

sleep 2
python3 scripts/hunt-zeek-logs.py logs
