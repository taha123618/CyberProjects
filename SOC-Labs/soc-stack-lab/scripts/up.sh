#!/usr/bin/env bash
# Usage: up.sh [wazuh|suricata|elastic|thehive|misp|velociraptor ...]  (default: all)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "Missing .env. Run scripts/setup.sh first." >&2; exit 1; }
mods=("$@")
[ ${#mods[@]} -gt 0 ] || mods=(wazuh suricata elastic thehive misp velociraptor)
for m in "${mods[@]}"; do
  echo "== $m"
  case $m in
    wazuh)
      [ -d vendor/wazuh-docker/single-node ] || { echo "Missing vendor/wazuh-docker/single-node. Run scripts/setup.sh first." >&2; exit 1; }
      (cd vendor/wazuh-docker/single-node && docker compose up -d) ;;
    misp)
      [ -d vendor/misp-docker ] || { echo "Missing vendor/misp-docker. Run scripts/setup.sh first." >&2; exit 1; }
      (cd vendor/misp-docker && docker compose up -d) ;;
    suricata)
      docker compose --env-file .env -f suricata/docker-compose.yml up -d
      if docker exec soc-suricata suricata-update; then
        docker restart soc-suricata
      else
        echo "WARN: suricata-update failed (offline or unreachable); continuing with existing/local rules." >&2
      fi ;;
    elastic|thehive|velociraptor)
      docker compose --env-file .env -f "$m/docker-compose.yml" up -d ;;
    *)
      echo "Unknown module: $m (expected: wazuh suricata elastic thehive misp velociraptor)" >&2
      exit 1 ;;
  esac
done
