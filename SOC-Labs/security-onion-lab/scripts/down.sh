#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -f pcaps/*.pcap output/*
  echo "Stopped Security Onion companion lab and removed generated PCAPs."
else
  docker compose down --remove-orphans
  echo "Stopped Security Onion companion lab (use --clean to delete PCAPs)."
fi
