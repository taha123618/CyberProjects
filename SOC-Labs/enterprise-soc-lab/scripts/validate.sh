#!/usr/bin/env bash
# Repository-side validation and security assertions for enterprise-soc-lab.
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
import sys, yaml
with open(sys.argv[1], "r", encoding="utf-8") as fh:
    yaml.safe_load(fh)
PY
  elif command -v ruby >/dev/null 2>&1; then
    ruby -ryaml -e '
      src = File.read(ARGV[0])
      if YAML.method(:safe_load).parameters.any? { |_, name| name == :aliases }
        YAML.safe_load(src, aliases: true)
      else
        YAML.safe_load(src)
      end
    ' "$path"
  else
    echo "Neither PyYAML nor ruby available to validate YAML: $path" >&2
    return 1
  fi
}

validate_compose() {
  local out
  if ! out=$(DOCKER_HOST=tcp://127.0.0.1:1 docker compose "$@" </dev/null 2>&1); then
    printf '%s\n' "$out" >&2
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

validate_cdb() {
  python3 - "$1" <<'PY'
import sys
from pathlib import Path
lines = [l.strip() for l in Path(sys.argv[1]).read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")]
assert lines, "CDB list is empty"
for line in lines:
    assert ":" in line and line.split(":", 1)[0] and line.split(":", 1)[1], f"Invalid CDB line: {line}"
PY
}

check_pinned_digests() {
  local df
  for df in target/Dockerfile soar-webhook/Dockerfile redteam/Dockerfile; do
    grep -qE '^FROM [^[:space:]]+@sha256:[0-9a-f]{64}$' "$df" || {
      echo "Unpinned base image in $df (require @sha256:...)" >&2
      return 1
    }
  done
}

check_secret_hygiene() {
  grep -q "<api_key>read-from-secret-file</api_key>" wazuh/config/manager-enterprise.xml.tpl &&
    grep -q "<use_password>yes</use_password>" wazuh/config/manager-enterprise.xml.tpl &&
    grep -q "https://wazuh-ent-soar:8443/alerts" wazuh/config/manager-enterprise.xml.tpl
}

check_ssh_hardening() {
  grep -qE '^PasswordAuthentication no$' target/sshd_config.d/enterprise-sshd.conf &&
    grep -qE '^PermitRootLogin no$' target/sshd_config.d/enterprise-sshd.conf &&
    grep -qE '^PubkeyAuthentication yes$' target/sshd_config.d/enterprise-sshd.conf
}

check_compose_security_posture() {
  local compose_json
  if python3 -c "import yaml" >/dev/null 2>&1; then
    compose_json=$(python3 -c 'import json, yaml; print(json.dumps(yaml.safe_load(open("docker-compose.yml", encoding="utf-8"))))') || return 1
  elif command -v ruby >/dev/null 2>&1; then
    compose_json=$(ruby -ryaml -rjson -e '
      src = File.read("docker-compose.yml")
      doc = YAML.method(:safe_load).parameters.any? { |_, name| name == :aliases } ? YAML.safe_load(src, aliases: true) : YAML.safe_load(src)
      puts JSON.generate(doc)
    ') || return 1
  else
    echo "Neither PyYAML nor ruby is available for check_compose_security_posture" >&2
    return 1
  fi
  COMPOSE_JSON="$compose_json" python3 - <<'PY'
import json
import os

data = json.loads(os.environ["COMPOSE_JSON"])
for name, svc in data["services"].items():
    assert "ports" not in svc, f"Unexpected host port publish in {name}"
    assert "no-new-privileges:true" in svc.get("security_opt", []), f"Missing no-new-privileges on {name}"
    assert "ALL" in svc.get("cap_drop", []), f"Missing cap_drop ALL on {name}"
    assert svc.get("pids_limit"), f"Missing pids_limit on {name}"
    assert svc.get("mem_limit") and svc.get("memswap_limit"), f"Missing mem/swap limits on {name}"
    assert svc.get("logging", {}).get("driver") == "json-file", f"Missing json-file logging on {name}"
for name in ("ent-soar", "ent-redteam"):
    assert data["services"][name].get("read_only") is True, f"{name} must use read_only rootfs"
assert data["services"]["ent-soar"]["networks"] == ["enterprise-siem-internal"]
PY
}

check_env_example_keys() {
  local key
  for key in \
    WAZUH_VERSION WAZUH_AGENT_BIND_IP WAZUH_DASHBOARD_PORT WAZUH_MANAGER_PORT \
    WAZUH_REGISTRATION_PORT WAZUH_SYSLOG_PORT WAZUH_API_PORT INDEXER_PORT \
    WAZUH_ADMIN_PASSWORD WAZUH_API_PASSWORD WAZUH_REGISTRATION_PASSWORD SOAR_WEBHOOK_TOKEN; do
    grep -qE "^${key}=" .env.example || return 1
  done
}

check_env_mode() {
  if [ -f .env ] && grep -q '^WAZUH_ADMIN_PASSWORD=' .env &&
     ! grep -q '^WAZUH_ADMIN_PASSWORD=$' .env; then
    local env_mode
    env_mode=$(stat -f '%Lp' .env 2>/dev/null || stat -c '%a' .env)
    [ "$env_mode" = 600 ] || {
      echo ".env must have mode 600 (found $env_mode)." >&2
      return 1
    }
  fi
}

check_markdown_links() {
  python3 - "$@" <<'PY'
import re, sys
from pathlib import Path

for raw in sys.argv[1:]:
    md = Path(raw)
    for target in re.findall(r"\[[^\]]+\]\(([^)#]+)", md.read_text(encoding="utf-8")):
        if target.startswith(("http://", "https://", "mailto:")):
            continue
        assert (md.parent / target).resolve().exists(), f"Missing link target {target} in {md}"
PY
}

check_vendor_certs() {
  local cert_dir="vendor/wazuh-docker/single-node/config/wazuh_indexer_ssl_certs"
  local cert
  for cert in root-ca.pem admin.pem admin-key.pem wazuh.manager.pem \
    wazuh.manager-key.pem wazuh.indexer.pem wazuh.indexer-key.pem \
    wazuh.dashboard.pem wazuh.dashboard-key.pem root-ca-manager.pem; do
    test -s "$cert_dir/$cert" || return 1
  done
  openssl verify -CAfile "$cert_dir/root-ca.pem" \
    "$cert_dir/admin.pem" "$cert_dir/wazuh.manager.pem" \
    "$cert_dir/wazuh.indexer.pem" "$cert_dir/wazuh.dashboard.pem" \
    "$cert_dir/root-ca-manager.pem" >/dev/null
}

check_vendor_loopback_ports() {
  (
    cd vendor/wazuh-docker/single-node
    local cfg
    cfg=$(DOCKER_HOST=tcp://127.0.0.1:1 docker compose config --format json </dev/null 2>&1) || {
      printf '%s\n' "$cfg" >&2
      return 1
    }
    printf '%s' "$cfg" | python3 -c '
import json, sys
from pathlib import Path

agent_bind = "127.0.0.1"
env_file = Path(".env")
if env_file.exists():
    for line in env_file.read_text(encoding="utf-8").splitlines():
        if line.startswith("WAZUH_AGENT_BIND_IP=") and line.split("=", 1)[1].strip():
            agent_bind = line.split("=", 1)[1].strip()

data = json.load(sys.stdin)
ports = [p for service in data["services"].values() for p in service.get("ports", [])]
if not ports:
    raise SystemExit("No Wazuh ports were configured")
for port in ports:
    target = port.get("target")
    expected = agent_bind if target in (1514, 1515) else "127.0.0.1"
    if port.get("host_ip") != expected:
        raise SystemExit(f"Unexpected host binding for port {target}: {port} (expected {expected})")
'
  )
}

check_vendor_no_default_creds() {
  if [ -f vendor/wazuh-docker/single-node/.wazuh-lab-configured ]; then
    if grep -Fq 'SecretPassword' vendor/wazuh-docker/single-node/docker-compose.yml ||
       grep -Fq 'MyS3cr37P450r.*-' vendor/wazuh-docker/single-node/docker-compose.yml ||
       grep -Fq 'MyS3cr37P450r.*-' vendor/wazuh-docker/single-node/config/wazuh_dashboard/wazuh.yml; then
      return 1
    fi
  fi
}

for path in scripts/*.sh target/scripts/*.sh endpoints/linux/*.sh endpoints/macos/*.sh; do
  check bash -n "$path"
done

check python3 -m py_compile soar-webhook/server.py
check python3 -m py_compile wazuh/integrations/custom-mtls-webhook.py
check python3 -m unittest discover -s tests -p 'test_*.py'

check validate_yaml docker-compose.yml
check validate_yaml docker-compose.override.yml
check validate_yaml ../../.github/workflows/soc-labs-ci.yml
check validate_compose --env-file .env.example -f docker-compose.yml config --quiet
check check_pinned_digests
check check_secret_hygiene
check check_ssh_hardening
check check_compose_security_posture
check validate_xml fragment wazuh/rules/enterprise_rules.xml
check validate_xml document wazuh/config/manager-enterprise.xml.tpl
check validate_xml document wazuh/config/active-response.xml
check validate_cdb wazuh/lists/ioc-ips
check validate_cdb wazuh/lists/ioc-hashes

if [ -d vendor/wazuh-docker/single-node ]; then
  check check_vendor_certs
  check check_vendor_loopback_ports
  check check_vendor_no_default_creds
fi

check check_env_mode
check check_env_example_keys
check check_markdown_links README.md exercises/README.md docs/architecture-and-hardening.md

for path in \
  .env.example \
  .gitignore \
  README.md \
  docs/architecture-and-hardening.md \
  exercises/README.md \
  docker-compose.yml \
  docker-compose.override.yml \
  soar-webhook/Dockerfile \
  soar-webhook/server.py \
  redteam/Dockerfile \
  target/Dockerfile \
  target/nginx/enterprise-site.conf \
  target/sshd_config.d/enterprise-sshd.conf \
  target/rules/enterprise-suricata.rules \
  target/auditd/99-enterprise-soc.rules \
  target/scripts/bootstrap.sh \
  wazuh/config/active-response.xml \
  wazuh/config/manager-enterprise.xml.tpl \
  wazuh/integrations/custom-mtls-webhook.py \
  wazuh/lists/ioc-hashes \
  wazuh/lists/ioc-ips \
  wazuh/rules/enterprise_rules.xml \
  endpoints/linux/99-enterprise-soc.rules \
  endpoints/linux/configure-linux-enterprise.sh \
  endpoints/windows/install-sysmon-enterprise.ps1 \
  endpoints/windows/run-enterprise-exercises.ps1 \
  endpoints/macos/configure-macos-enterprise.sh \
  endpoints/macos/run-macos-exercises.sh \
  tests/test_enterprise_soc.py \
  scripts/apply-indexer-security.sh \
  scripts/backup.sh \
  scripts/configure-lab.sh \
  scripts/down.sh \
  scripts/healthcheck.sh \
  scripts/restore.sh \
  scripts/run-exercises.sh \
  scripts/setup.sh \
  scripts/up.sh \
  scripts/validate.sh; do
  check test -f "$path"
done

if [ "$fail" -eq 0 ]; then
  echo "Enterprise SOC lab repository validation passed."
else
  echo "Enterprise SOC lab repository validation failed."
  exit 1
fi
