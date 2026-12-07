#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo "Missing .env. Run scripts/setup.sh first."; exit 1; }
mods=("$@")
[ "${#mods[@]}" -gt 0 ] || mods=(wazuh services)

for mod in "${mods[@]}"; do
  case "$mod" in
    wazuh)
      [ -f vendor/wazuh-docker/single-node/.wazuh-lab-configured ] || {
        echo "Wazuh stack is not configured. Run scripts/setup.sh first." >&2
        exit 1
      }
      docker network inspect enterprise-siem-internal >/dev/null 2>&1 || \
        docker network create --internal enterprise-siem-internal
      (cd vendor/wazuh-docker/single-node && docker compose up -d)
      bash scripts/apply-indexer-security.sh
      (cd vendor/wazuh-docker/single-node && docker compose restart wazuh.manager wazuh.dashboard)
      ;;
    services|target)
      for req in secrets/soar_token secrets/redteam_id_ed25519.pub certs/soar/ca.crt certs/soar/soar.crt certs/soar/soar.key; do
        [ -f "$req" ] || { echo "Missing $req. Run scripts/setup.sh first." >&2; exit 1; }
      done
      docker network inspect single-node_default >/dev/null 2>&1 || {
        echo "Network single-node_default not found. Run scripts/up.sh wazuh first." >&2
        exit 1
      }
      docker compose --env-file .env -f docker-compose.yml up -d --build
      ;;
    *)
      echo "Unknown module: $mod (expected: wazuh services)" >&2
      exit 1
      ;;
  esac
done
