#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf output/*
  echo "Stopped TheHive & Cortex lab and removed volumes."
else
  docker compose down --remove-orphans
  echo "Stopped TheHive & Cortex lab (volumes preserved; use --clean to reset)."
fi
