#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ ! -f .env ]]; then
  umask 077
  cp .env.example .env
  chmod 600 .env
fi
echo "Prepared .env (mode 600)."
