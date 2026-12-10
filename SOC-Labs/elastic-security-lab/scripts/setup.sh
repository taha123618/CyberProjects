#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

mkdir -p logs output

if [[ ! -f .env ]]; then
  cp .env.example .env
fi

gen_secret() { openssl rand -hex 24; }
set_if_empty() {
  local key="$1" val="$2"
  if grep -qE "^${key}=$" .env; then
    sed -i.bak "s|^${key}=$|${key}=${val}|" .env && rm -f .env.bak
  elif ! grep -qE "^${key}=" .env; then
    printf '%s=%s\n' "$key" "$val" >> .env
  fi
}

set_if_empty ELASTIC_PASSWORD "$(gen_secret)"
set_if_empty KIBANA_PASSWORD "$(gen_secret)"
set_if_empty KIBANA_ENCRYPTION_KEY "$(openssl rand -hex 32)"
chmod 600 .env

if [[ "$(uname -s)" == "Linux" ]]; then
  cur="$(sysctl -n vm.max_map_count 2>/dev/null || echo 0)"
  if [[ "$cur" -lt 262144 ]]; then
    echo "INFO: On Linux, ensure vm.max_map_count >= 262144: sudo sysctl -w vm.max_map_count=262144"
  fi
fi

echo "Setup complete. Credentials stored in $LAB_DIR/.env (mode 600)."
