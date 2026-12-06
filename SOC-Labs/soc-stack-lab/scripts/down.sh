#!/usr/bin/env bash
# Stops containers. Data volumes are kept.
cd "$(dirname "$0")/.."
for m in elastic suricata thehive velociraptor; do
  [ -f "$m/docker-compose.yml" ] && docker compose --env-file .env -f "$m/docker-compose.yml" down
done
if [ -d vendor/wazuh-docker/single-node ]; then
  (cd vendor/wazuh-docker/single-node && docker compose down)
fi
if [ -d vendor/misp-docker ]; then
  (cd vendor/misp-docker && docker compose down)
fi
