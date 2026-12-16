#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf output/* samples/generated/*
  echo "Stopped Sigma/YARA lab and cleared generated fixtures/outputs."
else
  docker compose down --remove-orphans
  echo "Stopped Sigma/YARA lab (use --clean to clear outputs)."
fi
