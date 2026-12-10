#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" != "--yes" || "${VELO_LAB_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]]; then
  echo "Usage: VELO_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-artifacts.sh --yes" >&2
  exit 1
fi

docker exec velo-lab-endpoint bash -c '
  mkdir -p /etc/cron.d /var/tmp/lab-forensics
  printf "# Benign Velociraptor DFIR lab persistence marker\n" > /etc/cron.d/velo_lab_test
  printf "SOC_LAB_DFIR_STAGED_FILE\n" > /var/tmp/lab-forensics/staged_payload.txt
'
echo "Planted benign forensic markers inside velo-lab-endpoint for VQL hunting."
