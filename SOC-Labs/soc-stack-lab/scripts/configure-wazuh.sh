#!/usr/bin/env bash
# Install integrations and rules. Pass --active-response to also enable blocking.
set -euo pipefail
cd "$(dirname "$0")/.."

enable_ar=0
if [ $# -gt 0 ]; then
  if [ "$#" -eq 1 ] && [ "$1" = "--active-response" ]; then
    enable_ar=1
  else
    echo "Usage: $0 [--active-response]" >&2
    exit 1
  fi
fi

if [ "$enable_ar" -eq 1 ] && [ "${SOC_LAB_ACTIVE_RESPONSE:-}" != "I_UNDERSTAND_THE_RISK" ]; then
  echo "Set SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK to enable firewall-blocking." >&2
  exit 1
fi

[ -f .env ] || { echo "Missing .env. Run scripts/setup.sh first." >&2; exit 1; }
MISP_API_KEY=$(python3 -c '
from pathlib import Path
for line in Path(".env").read_text(encoding="utf-8").splitlines():
    if line.startswith("MISP_API_KEY="):
        print(line.split("=", 1)[1].strip(), end="")
        break
')
THEHIVE_API_KEY=$(python3 -c '
from pathlib import Path
for line in Path(".env").read_text(encoding="utf-8").splitlines():
    if line.startswith("THEHIVE_API_KEY="):
        print(line.split("=", 1)[1].strip(), end="")
        break
')
: "${MISP_API_KEY:?set MISP_API_KEY in .env}"
: "${THEHIVE_API_KEY:?set THEHIVE_API_KEY in .env}"

W=vendor/wazuh-docker/single-node
CONF="$W/config/wazuh_cluster/wazuh_manager.conf"
[ -d "$W" ] || { echo "Missing $W. Run scripts/setup.sh first." >&2; exit 1; }
[ -f "$CONF" ] || { echo "Missing $CONF. Start Wazuh first so its cluster config exists." >&2; exit 1; }
C=$(cd "$W" && docker compose ps -q wazuh.manager)
[ -n "$C" ] || { echo "Wazuh manager is not running" >&2; exit 1; }

umask 077
mkdir -p secrets
printf '%s\n' "$MISP_API_KEY" > secrets/misp_api_key
printf '%s\n' "$THEHIVE_API_KEY" > secrets/thehive_api_key
chmod 600 secrets/misp_api_key secrets/thehive_api_key
docker exec "$C" mkdir -p /var/ossec/etc/secrets
docker cp secrets/misp_api_key "$C:/var/ossec/etc/secrets/misp_api_key"
docker cp secrets/thehive_api_key "$C:/var/ossec/etc/secrets/thehive_api_key"
docker exec "$C" chown root:wazuh /var/ossec/etc/secrets/misp_api_key /var/ossec/etc/secrets/thehive_api_key
docker exec "$C" chmod 640 /var/ossec/etc/secrets/misp_api_key /var/ossec/etc/secrets/thehive_api_key

for f in custom-misp.py custom-thehive.py; do
  docker cp "wazuh/integrations/$f" "$C:/var/ossec/integrations/$f"
  docker exec "$C" chown root:wazuh "/var/ossec/integrations/$f"
  docker exec "$C" chmod 750 "/var/ossec/integrations/$f"
done
docker cp wazuh/rules/local_rules.xml "$C:/var/ossec/etc/rules/local_rules.xml"
docker exec "$C" chown wazuh:wazuh /var/ossec/etc/rules/local_rules.xml

# Edit the host copy: the container overwrites its ossec.conf from it on start.
[ -f "$CONF.orig" ] || cp "$CONF" "$CONF.orig"
cat "$CONF.orig" > "$CONF"
cat wazuh/config/integrations.xml.tpl >> "$CONF"
if [ "$enable_ar" -eq 1 ]; then
  cat wazuh/config/active-response.xml >> "$CONF"
fi
chmod 640 "$CONF" 2>/dev/null || true
(cd "$W" && docker compose restart wazuh.manager)
C=$(cd "$W" && docker compose ps -q wazuh.manager)
for _ in $(seq 1 30); do
  if docker exec "$C" grep -q "custom-misp.py" /var/ossec/etc/ossec.conf 2>/dev/null; then
    break
  fi
  sleep 1
done
docker exec "$C" /var/ossec/bin/wazuh-analysisd -t
echo "Done. Check: docker exec $C tail -n 50 /var/ossec/logs/ossec.log"
