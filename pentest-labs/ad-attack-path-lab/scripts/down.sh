#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" == "--clean" ]]; then
  docker compose down -v --remove-orphans
else
  docker compose down --remove-orphans
fi
