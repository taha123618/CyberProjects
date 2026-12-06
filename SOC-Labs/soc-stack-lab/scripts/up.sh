#!/usr/bin/env bash
# Usage: up.sh [wazuh|suricata|elastic|thehive|misp|velociraptor ...]  (default: all)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "Missing .env. Run scripts/setup.sh first."; exit 1; }
mods=("$@")
[ ${#mods[@]} -gt 0 ] || mods=(wazuh suricata elastic thehive misp velociraptor)
for m in "${mods[@]}"; do
  echo "== $m"
  case $m in
    wazuh) (cd vendor/wazuh-docker/single-node && docker compose up -d) ;;
    misp)  (cd vendor/misp-docker && docker compose up -d) ;;
    suricata)
      docker compose --env-file .env -f suricata/docker-compose.yml up -d
      docker exec soc-suricata suricata-update && docker restart soc-suricata ;;
    *) docker compose --env-file .env -f "$m/docker-compose.yml" up -d ;;
  esac
done
