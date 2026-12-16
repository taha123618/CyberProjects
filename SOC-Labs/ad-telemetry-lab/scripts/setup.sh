#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ ! -f .env ]]; then
  umask 077
  cp .env.example .env
  chmod 600 .env
  echo "Created .env from .env.example (mode 600)."
else
  chmod 600 .env
fi
