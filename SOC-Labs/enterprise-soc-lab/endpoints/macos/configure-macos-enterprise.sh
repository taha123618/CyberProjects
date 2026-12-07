#!/usr/bin/env bash
# Configure the Wazuh macOS agent (/Library/Ossec/etc/ossec.conf) for enterprise SOC telemetry.
set -euo pipefail

CONF="/Library/Ossec/etc/ossec.conf"
[ -f "$CONF" ] || {
  echo "Wazuh macOS agent config not found at $CONF. Install and enroll the macOS Wazuh agent first." >&2
  exit 1
}
[ "$(id -u)" -eq 0 ] || {
  echo "Run with sudo: sudo bash $0" >&2
  exit 1
}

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

fim_dirs = [
    "/tmp",
    "/Users/Shared",
    "/Library/LaunchAgents",
    "/Library/LaunchDaemons",
    "/etc/sudoers.d",
]
home_agents = sorted(str(p) for p in Path("/Users").glob("*/Library/LaunchAgents") if p.is_dir())
fim_dirs.extend(home_agents)

for d in fim_dirs:
    node = next((n for n in syscheck.findall("directories") if (n.text or "").strip() == d), None)
    if node is None:
        node = ET.SubElement(syscheck, "directories")
        node.text = d
    node.set("check_all", "yes")
    node.set("realtime", "yes")

has_macos_log = any(
    (item.findtext("log_format") or "").strip().lower() == "macos"
    for b in blocks
    for item in b.findall("localfile")
)
if not has_macos_log:
    item = ET.SubElement(blocks[-1], "localfile")
    ET.SubElement(item, "location").text = "macos"
    ET.SubElement(item, "log_format").text = "macos"
    q = ET.SubElement(item, "query", {"type": "trace,log,activity", "level": "info"})
    q.text = (
        'process == "sudo" OR process == "sshd" OR process == "opendirectoryd" '
        'OR process == "tccd" OR subsystem == "com.apple.Authorization"'
    )

backup = config.with_suffix(".conf.bak")
if not backup.exists():
    shutil.copy2(config, backup)

rendered = []
for block in blocks:
    ET.indent(block, space="  ")
    rendered.append(ET.tostring(block, encoding="unicode"))
config.write_text("\n\n".join(rendered) + "\n", encoding="utf-8")
print("Configured enterprise macOS FIM and Unified Log monitoring.")
PY

/Library/Ossec/bin/wazuh-agentd -t
/Library/Ossec/bin/wazuh-control restart
