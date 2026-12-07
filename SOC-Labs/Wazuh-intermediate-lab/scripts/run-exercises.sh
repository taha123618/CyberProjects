#!/usr/bin/env bash
set -euo pipefail

WEB_CONTAINER="${WAZUH_INTERM_WEB_CONTAINER:-wazuh-interm-web}"
SENSOR_CONTAINER="${WAZUH_INTERM_SENSOR_CONTAINER:-wazuh-interm-sensor}"
WEB_MARKER="/var/www/html/interm-webshell-test.php"
CRON_MARKER="/etc/cron.d/wazuh_interm_test"

if [ "${1:-}" = "--cleanup" ]; then
  docker exec "$WEB_CONTAINER" rm -f "$WEB_MARKER"
  docker exec "$SENSOR_CONTAINER" rm -f "$CRON_MARKER"
  echo "Removed $WEB_MARKER and $CRON_MARKER"
  exit 0
fi

[ "${1:-}" = "--yes" ] || {
  echo "Usage: $0 --yes | --cleanup   (isolated lab only)" >&2
  exit 1
}
[ "${WAZUH_INTERM_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB before running these exercises." >&2
  exit 1
}

echo "[1/3] Web probes (path traversal, SQLi, scanner UA, web-shell URI) -> $WEB_CONTAINER"
docker exec "$SENSOR_CONTAINER" bash -lc '
set -euo pipefail
curl -s -o /dev/null "http://wazuh-interm-web/../../etc/passwd" || true
curl -s -o /dev/null "http://wazuh-interm-web/?id=1%20UNION%20SELECT%201" || true
curl -s -o /dev/null -A "sqlmap/1.7" "http://wazuh-interm-web/" || true
curl -s -o /dev/null "http://wazuh-interm-web/shell.php?cmd=id" || true
'

echo "[2/3] Real-time FIM (webroot PHP marker + /etc/cron.d marker)"
docker exec "$WEB_CONTAINER" bash -lc "mkdir -p /var/www/html && printf '<?php // Wazuh intermediate lab test marker\n' > '$WEB_MARKER'"
docker exec "$SENSOR_CONTAINER" bash -lc "printf '# Wazuh intermediate lab cron marker\n' > '$CRON_MARKER'"

echo "[3/3] CDB threat-intel IP + Suricata NIDS + SSH brute-force simulation -> $SENSOR_CONTAINER"
docker exec "$SENSOR_CONTAINER" bash -lc '
curl -sS -m 5 -A "wazuh-interm-nids-test" http://testmynids.org/uid/index.html >/dev/null 2>&1 || true
curl -s -m 2 http://198.51.100.42/ >/dev/null 2>&1 || true
curl -s -m 2 http://203.0.113.77/ >/dev/null 2>&1 || true
for i in $(seq 1 10); do
  ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 \
    invalid_user@127.0.0.1 true >/dev/null 2>&1 || true
done
'

echo "Exercises complete. Clean up markers with: bash scripts/run-exercises.sh --cleanup"
