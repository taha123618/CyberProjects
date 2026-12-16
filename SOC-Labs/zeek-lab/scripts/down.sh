#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -f logs/*.log
  echo "Stopped Zeek lab and cleared logs."
else
  docker compose down --remove-orphans
  echo "Stopped Zeek lab (use --clean to clear logs)."
fi
