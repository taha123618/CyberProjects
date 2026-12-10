#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf logs/*.jsonl output/*
  echo "Stopped Elastic Security lab and removed volumes/telemetry."
else
  docker compose down --remove-orphans
  echo "Stopped Elastic Security lab (volumes preserved; use --clean to reset)."
fi
