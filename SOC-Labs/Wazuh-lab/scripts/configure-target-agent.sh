#!/usr/bin/env bash
set -euo pipefail

CONTAINER="${WAZUH_LAB_TARGET_CONTAINER:-wazuh-lab-target}"

docker exec -i "$CONTAINER" python3 - <<'PY'
from pathlib import Path
import xml.etree.ElementTree as ET

config = Path("/var/ossec/etc/ossec.conf")
if not config.is_file():
    raise SystemExit("Wazuh agent is not installed; enroll it before configuring monitoring.")

tree = ET.parse(config)
root = tree.getroot()

syscheck = root.find("syscheck")
if syscheck is None:
    syscheck = ET.SubElement(root, "syscheck")
if syscheck.findtext("disabled") is None:
    ET.SubElement(syscheck, "disabled").text = "no"
if syscheck.findtext("frequency") is None:
    ET.SubElement(syscheck, "frequency").text = "300"
etc_node = next(
    (node for node in syscheck.findall("directories") if (node.text or "").strip() == "/etc"),
    None,
)
if etc_node is None:
    etc_node = ET.SubElement(syscheck, "directories")
    etc_node.text = "/etc"
etc_node.set("check_all", "yes")
etc_node.set("realtime", "yes")

for location, log_format in (
    ("/var/log/auth.log", "syslog"),
    ("/var/log/suricata/eve.json", "json"),
):
    if any(item.findtext("location") == location for item in root.findall("localfile")):
        continue
    item = ET.SubElement(root, "localfile")
    ET.SubElement(item, "log_format").text = log_format
    ET.SubElement(item, "location").text = location

ET.indent(tree, space="  ")
tree.write(config, encoding="utf-8", xml_declaration=True)
print("Configured /etc FIM, SSH auth logs, and Suricata eve.json.")
PY

docker exec "$CONTAINER" /var/ossec/bin/wazuh-control restart
