#!/usr/bin/env bash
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
    echo "Neither PyYAML nor ruby is available to validate YAML: $path" >&2
    return 1
  fi
}

check_env_example_keys() {
  local key
  for key in \
    WAZUH_VERSION WAZUH_DASHBOARD_PORT WAZUH_MANAGER_PORT \
    WAZUH_REGISTRATION_PORT WAZUH_SYSLOG_PORT WAZUH_API_PORT \
    INDEXER_PORT WAZUH_ADMIN_PASSWORD WAZUH_API_PASSWORD; do
    grep -qE "^${key}=" .env.example || return 1
  done
}

validate_compose() {
  local out
  if ! out=$(DOCKER_HOST=tcp://127.0.0.1:1 docker compose "$@" </dev/null 2>&1); then
    printf '%s\n' "$out" >&2
    return 1
  fi
}

check_no_path_drift() {
  local path="$1"
  ! grep -qE "(\bsoc-lab/|SOC-Labs/Wazuh-(lab|intermediate-lab|advanced-lab)(/|$|[[:space:]\`]))" "$path"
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

check_vendor_certs() {
  local cert_dir="vendor/wazuh-docker/single-node/config/wazuh_indexer_ssl_certs"
  local cert
  for cert in root-ca.pem admin.pem admin-key.pem wazuh.manager.pem \
    wazuh.manager-key.pem wazuh.indexer.pem wazuh.indexer-key.pem \
    wazuh.dashboard.pem wazuh.dashboard-key.pem root-ca-manager.pem; do
    test -s "$cert_dir/$cert" || {
      echo "Missing Wazuh certificate: $cert_dir/$cert" >&2
      return 1
    }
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
data = json.load(sys.stdin)
ports = [p for service in data["services"].values() for p in service.get("ports", [])]
if not ports:
    raise SystemExit("No Wazuh ports were configured")
for port in ports:
    if port.get("host_ip") != "127.0.0.1":
        raise SystemExit(f"Non-loopback host binding: {port}")
'
  )
}

check_vendor_no_default_creds() {
  if [ -f vendor/wazuh-docker/single-node/.wazuh-lab-configured ]; then
    if grep -Fq 'SecretPassword' vendor/wazuh-docker/single-node/docker-compose.yml ||
       grep -Fq 'MyS3cr37P450r.*-' vendor/wazuh-docker/single-node/docker-compose.yml ||
       grep -Fq 'MyS3cr37P450r.*-' vendor/wazuh-docker/single-node/config/wazuh_dashboard/wazuh.yml; then
      echo "Default Wazuh credentials remain in generated configuration." >&2
      return 1
    fi
  fi
}

for path in scripts/*.sh lab-target/scripts/*.sh; do
  check bash -n "$path"
done

check validate_yaml docker-compose.yml
check validate_yaml docker-compose.override.yml
check validate_compose --env-file .env.example -f docker-compose.yml config --quiet

if [ -d vendor/wazuh-docker/single-node ]; then
  check check_vendor_certs
  check check_vendor_loopback_ports
  check check_vendor_no_default_creds
fi

check check_env_mode
check check_env_example_keys

for path in README.md lab-target/README.md; do
  check check_no_path_drift "$path"
done
check check_markdown_links README.md lab-target/README.md

for path in \
  .env.example \
  .gitignore \
  README.md \
  docker-compose.yml \
  docker-compose.override.yml \
  lab-target/Dockerfile \
  lab-target/README.md \
  lab-target/rules/wazuh-lab.rules \
  lab-target/scripts/bootstrap.sh \
  lab-target/scripts/run-exercises.sh \
  lab-target/sshd_config.d/wazuh-lab.conf \
  scripts/apply-indexer-security.sh \
  scripts/configure-target-agent.sh \
  scripts/down.sh \
  scripts/setup.sh \
  scripts/up.sh \
  scripts/validate.sh; do
  check test -f "$path"
done

if [ "$fail" -eq 0 ]; then
  echo "Wazuh beginner-lab repository validation passed."
else
  echo "Wazuh beginner-lab repository validation failed."
  exit 1
fi
