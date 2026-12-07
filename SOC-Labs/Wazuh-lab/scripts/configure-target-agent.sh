#!/usr/bin/env bash
set -euo pipefail

CONTAINER="${WAZUH_LAB_TARGET_CONTAINER:-wazuh-lab-target}"

docker exec -i "$CONTAINER" python3 - <<'PY'
from pathlib import Path
import shutil
import xml.etree.ElementTree as ET

config = Path("/var/ossec/etc/ossec.conf")
if not config.is_file():
    raise SystemExit("Wazuh agent is not installed; enroll it before configuring monitoring.")

raw = config.read_text(encoding="utf-8")
# Wazuh ossec.conf can contain multiple top-level <ossec_config> blocks.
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

etc_node = next(
    (node for node in syscheck.findall("directories") if (node.text or "").strip() == "/etc"),
    None,
)
if etc_node is None:
    etc_node = ET.SubElement(syscheck, "directories")
    etc_node.text = "/etc"
etc_node.set("check_all", "yes")
etc_node.set("realtime", "yes")

existing_locations = {
    (item.findtext("location") or "").strip()
    for b in blocks
    for item in b.findall("localfile")
}
target_block = blocks[-1]
for location, log_format in (
    ("/var/log/auth.log", "syslog"),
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

rendered_blocks = []
for block in blocks:
    ET.indent(block, space="  ")
    rendered_blocks.append(ET.tostring(block, encoding="unicode"))
config.write_text("\n\n".join(rendered_blocks) + "\n", encoding="utf-8")
print("Configured /etc FIM, SSH auth logs, and Suricata eve.json.")
PY

docker exec "$CONTAINER" /var/ossec/bin/wazuh-agentd -t
docker exec "$CONTAINER" /var/ossec/bin/wazuh-control restart
