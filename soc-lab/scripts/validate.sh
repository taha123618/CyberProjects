#!/usr/bin/env bash
# Repository-side validation only. Does not start containers or perform live tests.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
check() {
  if "$@"; then
    echo "PASS $*"
  else
    echo "FAIL $*"
    fail=1
  fi
}

bash -n scripts/*.sh
python3 -m py_compile wazuh/integrations/*.py
python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path

for path in (Path("wazuh/rules/local_rules.xml"),):
    ET.fromstring("<root>" + path.read_text() + "</root>")

for path in (
    Path("endpoints/linux-agent-snippet.xml"),
    Path("wazuh/config/active-response.xml"),
):
    ET.parse(path)

print("PASS XML syntax")
PY

check test -f .env.example
check test -f README.md
check test -f elastic/docker-compose.yml
check test -f elastic/filebeat.yml
check test -f thehive/docker-compose.yml
check test -f misp/docker-compose.override.yml
check test -f velociraptor/docker-compose.yml
check test -f suricata/docker-compose.yml
check test -f suricata/local.rules
check test -f wazuh/docker-compose.override.yml
check test -f wazuh/rules/local_rules.xml
check test -f wazuh/integrations/custom-misp.py
check test -f wazuh/integrations/custom-thehive.py
check test -f endpoints/install-sysmon.ps1
check test -f docs/purple-team.md
check test -f docs/kibana-dashboard.md
check test -f docs/wireshark.md
check test -f docs/incident-report-template.md
check test -f docs/docker-setup.md
check test -f docs/endpoints-and-integrations.md

for path in scripts/*.sh wazuh/integrations/*.py; do
  [ "$path" = "scripts/validate.sh" ] && continue
  if grep -R "YOUR_.*API_KEY\|PLACEHOLDER" "$path" >/dev/null 2>&1; then
    echo "FAIL placeholder secret check: $path"
    fail=1
  else
    echo "PASS placeholder secret check: $path"
  fi
done

if [ "$fail" -eq 0 ]; then
  echo "Repository validation passed."
else
  echo "Repository validation failed."
  exit 1
fi
