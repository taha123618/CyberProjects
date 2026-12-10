#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf output/*
  echo "Stopped OSSIM companion lab and cleaned outputs."
else
  docker compose down --remove-orphans
  echo "Stopped OSSIM companion lab."
fi
