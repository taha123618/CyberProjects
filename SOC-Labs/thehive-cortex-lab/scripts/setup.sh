#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p output
[[ -f .env ]] || cp .env.example .env

set_if_empty() {
  local key="$1" val="$2"
  if grep -qE "^${key}=$" .env; then
    sed -i.bak "s|^${key}=$|${key}=${val}|" .env && rm -f .env.bak
  fi
}
set_if_empty THEHIVE_SECRET "$(openssl rand -hex 32)"
set_if_empty CORTEX_SECRET "$(openssl rand -hex 32)"
chmod 600 .env
echo "TheHive & Cortex lab initialized (.env mode 600)."
