#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

W=vendor/wazuh-docker/single-node
CONF="$W/config/wazuh_cluster/wazuh_manager.conf"
[ -d "$W" ] || { echo "Missing $W. Run scripts/setup.sh first." >&2; exit 1; }
[ -f "$CONF" ] || { echo "Missing $CONF. Start Wazuh first with scripts/up.sh wazuh." >&2; exit 1; }
MGR=$(cd "$W" && docker compose ps -q wazuh.manager)
[ -n "$MGR" ] || { echo "Wazuh manager is not running." >&2; exit 1; }

docker cp wazuh/lists/malicious-ips "$MGR:/var/ossec/etc/lists/malicious-ips"
docker exec "$MGR" chown root:wazuh /var/ossec/etc/lists/malicious-ips
docker exec "$MGR" chmod 660 /var/ossec/etc/lists/malicious-ips

docker cp wazuh/rules/intermediate_rules.xml "$MGR:/var/ossec/etc/rules/intermediate_rules.xml"
docker exec "$MGR" chown wazuh:wazuh /var/ossec/etc/rules/intermediate_rules.xml
docker exec "$MGR" chmod 660 /var/ossec/etc/rules/intermediate_rules.xml

[ -f "$CONF.orig" ] || cp "$CONF" "$CONF.orig"
cat "$CONF.orig" > "$CONF"
cat wazuh/config/manager-cdb.xml >> "$CONF"
(cd "$W" && docker compose restart wazuh.manager)
MGR=$(cd "$W" && docker compose ps -q wazuh.manager)
for _ in $(seq 1 30); do
  if docker exec "$MGR" grep -q "etc/lists/malicious-ips" /var/ossec/etc/ossec.conf 2>/dev/null; then
    break
  fi
  sleep 1
done
docker exec "$MGR" /var/ossec/bin/wazuh-makelists
docker exec "$MGR" /var/ossec/bin/wazuh-control restart

configure_agent() {
  local container="$1"
  local mode="$2"
  if ! docker ps -q --filter "name=^/${container}$" | grep -q .; then
    echo "Skipping $container: container is not running." >&2
    return 0
  fi
  if ! docker exec "$container" test -f /var/ossec/etc/ossec.conf; then
    echo "Skipping $container: Wazuh agent is not enrolled yet." >&2
    return 0
  fi

  docker exec -i "$container" python3 - "$mode" <<'PY'
from pathlib import Path
import re
import shutil
import sys
import xml.etree.ElementTree as ET

mode = sys.argv[1]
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

fim_dirs = ["/etc"]
if mode == "web":
    fim_dirs.append("/var/www/html")

for d in fim_dirs:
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
desired_logs = [("/var/log/auth.log", "syslog")]
if mode == "web":
    desired_logs.extend([
        ("/var/log/nginx/access.log", "apache"),
        ("/var/log/nginx/error.log", "syslog"),
    ])
else:
    desired_logs.append(("/var/log/suricata/eve.json", "json"))

target_block = blocks[-1]
for location, log_format in desired_logs:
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
print(f"Configured {mode} agent monitoring.")
PY

  docker exec "$container" /var/ossec/bin/wazuh-agentd -t
  docker exec "$container" /var/ossec/bin/wazuh-control restart
}

configure_agent wazuh-interm-web web
configure_agent wazuh-interm-sensor sensor
echo "Intermediate lab configuration complete."
