#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf logs/* output/*
  echo "Stopped honeypot lab and cleared volumes."
else
  docker compose down --remove-orphans
  echo "Stopped honeypot lab (use --clean to wipe volumes)."
fi
