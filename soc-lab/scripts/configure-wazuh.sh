#!/usr/bin/env bash
# Install integrations and rules. Pass --active-response to also enable blocking.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; . ./.env; set +a
: "${MISP_API_KEY:?set MISP_API_KEY in .env}"
: "${THEHIVE_API_KEY:?set THEHIVE_API_KEY in .env}"
W=vendor/wazuh-docker/single-node
CONF="$W/config/wazuh_cluster/wazuh_manager.conf"
C=$(cd "$W" && docker compose ps -q wazuh.manager)
[ -n "$C" ] || { echo "Wazuh manager is not running"; exit 1; }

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
sed -e "s|__MISP_API_KEY__|$MISP_API_KEY|" -e "s|__THEHIVE_API_KEY__|$THEHIVE_API_KEY|" \
  wazuh/config/integrations.xml.tpl >> "$CONF"
if [ "${1:-}" = "--active-response" ]; then
  [ "${SOC_LAB_ACTIVE_RESPONSE:-}" = "I_UNDERSTAND_THE_RISK" ] || {
    echo "Set SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK to enable firewall-blocking."
    exit 1
  }
  cat wazuh/config/active-response.xml >> "$CONF"
fi
(cd "$W" && docker compose restart wazuh.manager)
echo "Done. Check: docker exec $C tail -n 50 /var/ossec/logs/ossec.log"
