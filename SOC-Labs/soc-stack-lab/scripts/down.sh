#!/usr/bin/env bash
# Stops containers. Data volumes are kept.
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

for m in elastic suricata thehive velociraptor; do
  if [ -f "$m/docker-compose.yml" ]; then
    docker compose "${env_args[@]}" -f "$m/docker-compose.yml" down "${down_args[@]}"
  fi
done
if [ -d vendor/wazuh-docker/single-node ]; then
  (cd vendor/wazuh-docker/single-node && docker compose down "${down_args[@]}")
fi
if [ -d vendor/misp-docker ]; then
  (cd vendor/misp-docker && docker compose down "${down_args[@]}")
fi
