#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf output/*
  echo "Stopped timeline forensics lab and cleared output."
else
  docker compose down --remove-orphans
  echo "Stopped timeline forensics lab (use --clean to clear output)."
fi
