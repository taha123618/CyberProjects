#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
  rm -rf etc/* datastore/* output/*
  echo "Stopped Velociraptor lab and wiped server config/datastore."
else
  docker compose down --remove-orphans
  echo "Stopped Velociraptor lab (datastore preserved; use --clean to reset)."
fi
