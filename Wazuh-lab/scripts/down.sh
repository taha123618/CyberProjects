#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

docker compose --env-file .env -f docker-compose.yml down --remove-orphans
if [ -d vendor/wazuh-docker/single-node ]; then
  (cd vendor/wazuh-docker/single-node && docker compose down --remove-orphans)
fi
