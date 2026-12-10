#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -f logs/eve.json logs/*.log
  echo "Stopped Suricata lab and cleared volumes/logs."
else
  docker compose down --remove-orphans
  echo "Stopped Suricata lab (use --clean to wipe logs and EveBox data)."
fi
