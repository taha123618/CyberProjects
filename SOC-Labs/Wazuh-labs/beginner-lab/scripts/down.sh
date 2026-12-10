#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

env_args=()
if [ -f .env ]; then
  env_args=(--env-file .env)
elif [ -f .env.example ]; then
  env_args=(--env-file .env.example)
fi

down_args=(--remove-orphans)
if [ "${1:-}" = "--clean" ] || [ "${1:-}" = "-v" ]; then
  down_args+=(-v)
fi

docker compose "${env_args[@]}" -f docker-compose.yml down "${down_args[@]}"
if [ -d vendor/wazuh-docker/single-node ]; then
  (cd vendor/wazuh-docker/single-node && docker compose down "${down_args[@]}")
fi
