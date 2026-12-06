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
set -a; . ./.env; set +a
: "${MISP_API_KEY:?set MISP_API_KEY in .env}"
: "${THEHIVE_API_KEY:?set THEHIVE_API_KEY in .env}"

W=vendor/wazuh-docker/single-node
CONF="$W/config/wazuh_cluster/wazuh_manager.conf"
[ -d "$W" ] || { echo "Missing $W. Run scripts/setup.sh first." >&2; exit 1; }
[ -f "$CONF" ] || { echo "Missing $CONF. Start Wazuh first so its cluster config exists." >&2; exit 1; }
C=$(cd "$W" && docker compose ps -q wazuh.manager)
[ -n "$C" ] || { echo "Wazuh manager is not running" >&2; exit 1; }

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
python3 - wazuh/config/integrations.xml.tpl >> "$CONF" <<'PY'
import os
import sys
from xml.sax.saxutils import escape

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    tpl = fh.read()

tpl = tpl.replace("__MISP_API_KEY__", escape(os.environ["MISP_API_KEY"]))
tpl = tpl.replace("__THEHIVE_API_KEY__", escape(os.environ["THEHIVE_API_KEY"]))
sys.stdout.write(tpl)
PY
if [ "$enable_ar" -eq 1 ]; then
  cat wazuh/config/active-response.xml >> "$CONF"
fi
(cd "$W" && docker compose restart wazuh.manager)
echo "Done. Check: docker exec $C tail -n 50 /var/ossec/logs/ossec.log"
