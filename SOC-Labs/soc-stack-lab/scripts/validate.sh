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

validate_yaml() {
  local path="$1"
  if python3 -c "import yaml" >/dev/null 2>&1; then
    python3 - "$path" <<'PY'
import sys
import yaml


class ComposeSafeLoader(yaml.SafeLoader):
    pass


def _construct_compose_tag(loader, node):
    if isinstance(node, yaml.ScalarNode):
        return loader.construct_scalar(node)
    if isinstance(node, yaml.SequenceNode):
        return loader.construct_sequence(node)
    if isinstance(node, yaml.MappingNode):
        return loader.construct_mapping(node)
    return None


for _tag in ("!override", "!reset"):
    ComposeSafeLoader.add_constructor(_tag, _construct_compose_tag)

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    yaml.load(fh, Loader=ComposeSafeLoader)
PY
  elif command -v ruby >/dev/null 2>&1; then
    ruby -ryaml -e '
      src = File.read(ARGV[0])
      src = src.gsub(/!(?:override|reset)(?=\s|$)/, "")
      if YAML.method(:safe_load).parameters.any? { |_, name| name == :aliases }
        YAML.safe_load(src, aliases: true)
      else
        YAML.safe_load(src)
      end
    ' "$path"
  else
    echo "Neither PyYAML nor ruby is available to validate YAML: $path" >&2
    return 1
  fi
}

validate_xml() {
  local mode="$1"
  local path="$2"
  python3 - "$mode" "$path" <<'PY'
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

mode, path = sys.argv[1], Path(sys.argv[2])
if mode == "fragment":
    ET.fromstring("<root>" + path.read_text(encoding="utf-8") + "</root>")
else:
    ET.parse(path)
PY
}

validate_compose() {
  local out
  if ! out=$(DOCKER_HOST=tcp://127.0.0.1:1 docker compose "$@" </dev/null 2>&1); then
    printf '%s\n' "$out" >&2
    return 1
  fi
}

check_no_placeholder_secret() {
  local path="$1"
  ! grep -qE "YOUR_.*API_KEY|PLACEHOLDER" "$path"
}

check_template_placeholders() {
  [ "$(grep -c '<api_key>read-from-secret-file</api_key>' wazuh/config/integrations.xml.tpl)" -eq 2 ]
}

check_env_example_keys() {
  local key
  for key in \
    CAPTURE_IFACE DOCKER_HOST_IP WAZUH_ADMIN_PASSWORD WAZUH_API_PASSWORD \
    ELASTIC_PASSWORD KIBANA_PASSWORD KIBANA_ENCRYPTION_KEY THEHIVE_SECRET \
    VELOCIRAPTOR_PASSWORD MISP_ADMIN_PASSWORD MISP_API_KEY THEHIVE_API_KEY; do
    grep -qE "^${key}=" .env.example || return 1
  done
}

check_no_path_drift() {
  local path="$1"
  ! grep -qE "(~/soc-stack|\bsoc-lab/)" "$path"
}

for path in scripts/*.sh; do
  check bash -n "$path"
done

for path in wazuh/integrations/*.py; do
  check python3 -m py_compile "$path"
done

while IFS= read -r path; do
  path="${path#./}"
  check validate_yaml "$path"
done < <(find . -maxdepth 3 -path ./vendor -prune -o \( -name '*.yml' -o -name '*.yaml' \) -print | sort)

if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  for path in \
    elastic/docker-compose.yml \
    suricata/docker-compose.yml \
    thehive/docker-compose.yml \
    velociraptor/docker-compose.yml; do
    check validate_compose --env-file .env.example -f "$path" config -q
  done
fi

check validate_xml fragment wazuh/rules/local_rules.xml
for path in \
  endpoints/linux-agent-snippet.xml \
  wazuh/config/active-response.xml \
  wazuh/config/integrations.xml.tpl; do
  check validate_xml document "$path"
done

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
check test -f wazuh/config/active-response.xml
check test -f wazuh/config/integrations.xml.tpl
check test -f wazuh/rules/local_rules.xml
check test -f wazuh/integrations/custom-misp.py
check test -f wazuh/integrations/custom-thehive.py
check test -f endpoints/install-sysmon.ps1
check test -f endpoints/linux-agent-snippet.xml
check test -f docs/purple-team.md
check test -f docs/kibana-dashboard.md
check test -f docs/wireshark.md
check test -f docs/incident-report-template.md
check test -f docs/docker-setup.md
check test -f docs/endpoints-and-integrations.md

for path in scripts/*.sh wazuh/integrations/*.py; do
  [ "$path" = "scripts/validate.sh" ] && continue
  check check_no_placeholder_secret "$path"
done

check check_template_placeholders
check check_env_example_keys

for path in README.md docs/*.md scripts/*.sh wazuh/config/* wazuh/integrations/*.py endpoints/*; do
  [ "$path" = "scripts/validate.sh" ] && continue
  check check_no_path_drift "$path"
done

if [ "$fail" -eq 0 ]; then
  echo "Repository validation passed."
else
  echo "Repository validation failed."
  exit 1
fi
