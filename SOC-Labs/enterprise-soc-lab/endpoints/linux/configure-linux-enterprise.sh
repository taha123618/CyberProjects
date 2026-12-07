#!/usr/bin/env bash
# Configure an external Linux Wazuh agent with auditd syscall rules and enterprise FIM/log collection.
set -euo pipefail
cd "$(dirname "$0")"

CONF="/var/ossec/etc/ossec.conf"
[ -f "$CONF" ] || {
  echo "Wazuh Linux agent config not found at $CONF. Enroll the Linux Wazuh agent first." >&2
  exit 1
}
[ "$(id -u)" -eq 0 ] || {
  echo "Run with sudo: sudo bash $0" >&2
  exit 1
}

if command -v augenrules >/dev/null 2>&1 && [ -d /etc/audit/rules.d ]; then
  install -m 640 99-enterprise-soc.rules /etc/audit/rules.d/99-enterprise-soc.rules
  augenrules --load || true
  systemctl restart auditd 2>/dev/null || service auditd restart 2>/dev/null || true
else
  echo "auditd/augenrules not found; install auditd for syscall telemetry (execve/shadow access)." >&2
fi

python3 - "$CONF" <<'PY'
from pathlib import Path
import re
import shutil
import sys
import xml.etree.ElementTree as ET

config = Path(sys.argv[1])
raw = re.sub(r"^\s*<\?xml[^>]*\?>\s*", "", config.read_text(encoding="utf-8"))
wrapper = ET.fromstring(f"<wazuh_root>\n{raw}\n</wazuh_root>")
blocks = wrapper.findall("ossec_config")
if not blocks:
    raise SystemExit("No <ossec_config> block found in ossec.conf.")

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

for d in ("/etc", "/tmp", "/dev/shm"):
    if Path(d).exists():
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
for location, log_format in (("/var/log/audit/audit.log", "audit"), ("/var/log/auth.log", "syslog")):
    if location not in existing_locations:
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
print("Configured Linux enterprise auditd + FIM monitoring.")
PY

/var/ossec/bin/wazuh-agentd -t
/var/ossec/bin/wazuh-control restart
