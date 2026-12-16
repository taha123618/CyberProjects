#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ -d vendor/misp-docker ]]; then
  if [[ "${1:-}" == "--clean" ]]; then
    (cd vendor/misp-docker && docker compose down -v --remove-orphans)
    rm -rf output/*
    echo "Stopped MISP lab and removed volumes/exports."
  else
    (cd vendor/misp-docker && docker compose down --remove-orphans)
    echo "Stopped MISP lab (volumes preserved; use --clean to reset)."
  fi
fi
