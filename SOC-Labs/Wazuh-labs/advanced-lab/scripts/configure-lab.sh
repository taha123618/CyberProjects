#!/usr/bin/env bash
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

if [ "$enable_ar" -eq 1 ] && [ "${WAZUH_ADV_ACTIVE_RESPONSE:-}" != "I_UNDERSTAND_THE_RISK" ]; then
  echo "Set WAZUH_ADV_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK to enable firewall-drop active response." >&2
  exit 1
fi

[ -f .env ] || { echo "Missing .env. Run scripts/setup.sh first." >&2; exit 1; }
set -a; . ./.env; set +a
: "${SOAR_WEBHOOK_TOKEN:?set SOAR_WEBHOOK_TOKEN in .env}"

W=vendor/wazuh-docker/single-node
CONF="$W/config/wazuh_cluster/wazuh_manager.conf"
[ -d "$W" ] || { echo "Missing $W. Run scripts/setup.sh first." >&2; exit 1; }
[ -f "$CONF" ] || { echo "Missing $CONF. Start Wazuh first with scripts/up.sh wazuh." >&2; exit 1; }
MGR=$(cd "$W" && docker compose ps -q wazuh.manager)
[ -n "$MGR" ] || { echo "Wazuh manager is not running." >&2; exit 1; }

for list_name in ioc-ips ioc-hashes; do
  docker cp "wazuh/lists/$list_name" "$MGR:/var/ossec/etc/lists/$list_name"
  docker exec "$MGR" chown root:wazuh "/var/ossec/etc/lists/$list_name"
  docker exec "$MGR" chmod 660 "/var/ossec/etc/lists/$list_name"
done

docker cp wazuh/integrations/custom-webhook.py "$MGR:/var/ossec/integrations/custom-webhook.py"
docker exec "$MGR" chown root:wazuh /var/ossec/integrations/custom-webhook.py
docker exec "$MGR" chmod 750 /var/ossec/integrations/custom-webhook.py

docker cp wazuh/rules/advanced_rules.xml "$MGR:/var/ossec/etc/rules/advanced_rules.xml"
docker exec "$MGR" chown wazuh:wazuh /var/ossec/etc/rules/advanced_rules.xml
docker exec "$MGR" chmod 660 /var/ossec/etc/rules/advanced_rules.xml

[ -f "$CONF.orig" ] || cp "$CONF" "$CONF.orig"
cat "$CONF.orig" > "$CONF"
python3 - wazuh/config/manager-advanced.xml.tpl >> "$CONF" <<'PY'
import os
import sys
from xml.sax.saxutils import escape

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    tpl = fh.read()
sys.stdout.write(tpl.replace("__SOAR_WEBHOOK_TOKEN__", escape(os.environ["SOAR_WEBHOOK_TOKEN"])))
PY
if [ "$enable_ar" -eq 1 ]; then
  cat wazuh/config/active-response.xml >> "$CONF"
fi
(cd "$W" && docker compose restart wazuh.manager)
MGR=$(cd "$W" && docker compose ps -q wazuh.manager)
for _ in $(seq 1 30); do
  if docker exec "$MGR" grep -q "etc/lists/ioc-hashes" /var/ossec/etc/ossec.conf 2>/dev/null; then
    break
  fi
  sleep 1
done
docker exec "$MGR" /var/ossec/bin/wazuh-makelists
docker exec "$MGR" /var/ossec/bin/wazuh-control restart

TARGET="${WAZUH_ADV_TARGET_CONTAINER:-wazuh-adv-target}"
if docker ps -q --filter "name=^/${TARGET}$" | grep -q .; then
  if docker exec "$TARGET" test -f /var/ossec/etc/ossec.conf; then
    docker exec -i "$TARGET" python3 - <<'PY'
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

config = Path("/var/ossec/etc/ossec.conf")
raw = re.sub(r"^\s*<\?xml[^>]*\?>\s*", "", config.read_text(encoding="utf-8"))
wrapper = ET.fromstring(f"<wazuh_root>\n{raw}\n</wazuh_root>")
blocks = wrapper.findall("ossec_config")
if not blocks:
    raise SystemExit("No <ossec_config> block found in /var/ossec/etc/ossec.conf.")

syscheck = next((b.find("syscheck") for b in blocks if b.find("syscheck") is not None), None)
if syscheck is None:
    syscheck = ET.SubElement(blocks[0], "syscheck")

disabled = syscheck.find("disabled")
if disabled is None:
    ET.SubElement(syscheck, "disabled").text = "no"
elif (disabled.text or "").strip().lower() == "yes":
    disabled.text = "no"

if syscheck.findtext("frequency") is None:
    ET.SubElement(syscheck, "frequency").text = "300"

for d in ("/etc", "/tmp", "/var/www/html"):
    node = next((n for n in syscheck.findall("directories") if (n.text or "").strip() == d), None)
    if node is None:
        node = ET.SubElement(syscheck, "directories")
        node.text = d
    node.set("check_all", "yes")
    node.set("realtime", "yes")

existing_locations = {
    (item.findtext("location") or "").strip()
    for b in blocks
    for item in b.findall("localfile")
}
target_block = blocks[-1]
for location, log_format in (
    ("/var/log/auth.log", "syslog"),
    ("/var/log/nginx/access.log", "apache"),
    ("/var/log/nginx/error.log", "syslog"),
    ("/var/log/suricata/eve.json", "json"),
):
    if location in existing_locations:
        continue
    item = ET.SubElement(target_block, "localfile")
    ET.SubElement(item, "log_format").text = log_format
    ET.SubElement(item, "location").text = location

backup = config.with_suffix(".conf.bak")
if not backup.exists():
    shutil.copy2(config, backup)

rendered = []
for block in blocks:
    ET.indent(block, space="  ")
    rendered.append(ET.tostring(block, encoding="unicode"))
config.write_text("\n\n".join(rendered) + "\n", encoding="utf-8")
print("Configured advanced target monitoring.")
PY
    docker exec "$TARGET" /var/ossec/bin/wazuh-agentd -t
    docker exec "$TARGET" /var/ossec/bin/wazuh-control restart
  else
    echo "Skipping $TARGET: Wazuh agent is not enrolled yet." >&2
  fi
else
  echo "Skipping $TARGET: container is not running." >&2
fi

echo "Advanced lab configuration complete."
