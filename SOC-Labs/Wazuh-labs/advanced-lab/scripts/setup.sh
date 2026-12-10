#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

for command in docker git openssl python3; do
  command -v "$command" >/dev/null || {
    echo "Required command is missing: $command" >&2
    exit 1
  }
done
docker compose version >/dev/null
docker info >/dev/null 2>&1 || {
  echo "Docker daemon is not running or unreachable." >&2
  exit 1
}

if [ "$(uname -s)" = "Linux" ]; then
  cur_map_count="$(sysctl -n vm.max_map_count 2>/dev/null || echo 0)"
  if [ "$cur_map_count" -lt 262144 ]; then
    echo "vm.max_map_count=262144" | sudo tee /etc/sysctl.d/99-wazuh-lab.conf >/dev/null
    sudo sysctl -w vm.max_map_count=262144
  fi
else
  echo "macOS/Windows Docker Desktop: allocate at least 6 GB RAM."
fi

if [ ! -f .env ]; then
  cp .env.example .env
fi
chmod 600 .env

python3 - <<'PY'
from pathlib import Path

path = Path(".env")
example = Path(".env.example")
existing = path.read_text().splitlines()
keys = {line.partition("=")[0] for line in existing if line and not line.startswith("#")}
for line in example.read_text().splitlines():
    key, sep, _ = line.partition("=")
    if sep and key not in keys:
        existing.append(line)
path.write_text("\n".join(existing) + "\n")
PY

while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    ""|\#*) continue ;;
    *=*) key="${line%%=*}"; value="${line#*=}" ;;
    *) echo "Invalid .env entry: $line" >&2; exit 1 ;;
  esac
  case "$key" in
    WAZUH_VERSION|WAZUH_AGENT_BIND_IP|WAZUH_DASHBOARD_PORT|WAZUH_MANAGER_PORT|WAZUH_REGISTRATION_PORT|WAZUH_SYSLOG_PORT|WAZUH_API_PORT|INDEXER_PORT|WAZUH_ADMIN_PASSWORD|WAZUH_API_PASSWORD|SOAR_WEBHOOK_TOKEN) ;;
    *) echo "Unsupported setting in .env: $key" >&2; exit 1 ;;
  esac
  if { [ "$key" = WAZUH_ADMIN_PASSWORD ] || [ "$key" = WAZUH_API_PASSWORD ] || [ "$key" = SOAR_WEBHOOK_TOKEN ]; } && [ -z "$value" ]; then
    export "$key="
    continue
  fi
  case "$value" in
    *[!A-Za-z0-9._!-]*|"") echo "Invalid value for $key" >&2; exit 1 ;;
  esac
  export "$key=$value"
done < .env

validate_password() {
  local name="$1"
  local value="$2"
  [ -z "$value" ] && return
  if [ "${#value}" -lt 12 ] || [ "${#value}" -gt 64 ] ||
     [[ "$value" != *[A-Z]* ]] || [[ "$value" != *[a-z]* ]] ||
     [[ "$value" != *[0-9]* ]] ||
     { [[ "$value" != *"!"* ]] && [[ "$value" != *"."* ]] &&
       [[ "$value" != *"_"* ]] && [[ "$value" != *"-"* ]]; }; then
    echo "$name must be 12-64 characters and include uppercase, lowercase, a number, and a symbol. Set it blank to generate one for a new lab." >&2
    exit 1
  fi
}
validate_password WAZUH_ADMIN_PASSWORD "${WAZUH_ADMIN_PASSWORD:-}"
validate_password WAZUH_API_PASSWORD "${WAZUH_API_PASSWORD:-}"

if [[ ! "$WAZUH_VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "WAZUH_VERSION must be a version tag such as v4.14.7" >&2
  exit 1
fi
WAZUH_AGENT_BIND_IP="${WAZUH_AGENT_BIND_IP:-127.0.0.1}"
python3 - "$WAZUH_AGENT_BIND_IP" <<'PY'
import ipaddress, sys
ipaddress.IPv4Address(sys.argv[1])
PY
for port in "$WAZUH_DASHBOARD_PORT" "$WAZUH_MANAGER_PORT" \
  "$WAZUH_REGISTRATION_PORT" "$WAZUH_SYSLOG_PORT" "$WAZUH_API_PORT" "$INDEXER_PORT"; do
  case "$port" in
    *[!0-9]*|"") echo "Ports in .env must be numeric." >&2; exit 1 ;;
  esac
  [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || {
    echo "Port must be between 1 and 65535: $port" >&2
    exit 1
  }
done

if [ -z "${WAZUH_ADMIN_PASSWORD:-}" ]; then
  WAZUH_ADMIN_PASSWORD="$(openssl rand -hex 20)Aa1!"
  export WAZUH_ADMIN_PASSWORD
fi
if [ -z "${WAZUH_API_PASSWORD:-}" ]; then
  WAZUH_API_PASSWORD="$(openssl rand -hex 12)Aa1!"
  export WAZUH_API_PASSWORD
fi
if [ -z "${SOAR_WEBHOOK_TOKEN:-}" ]; then
  SOAR_WEBHOOK_TOKEN="$(openssl rand -hex 20)"
  export SOAR_WEBHOOK_TOKEN
fi
python3 - <<'PY'
from pathlib import Path
import os

path = Path(".env")
lines = [
    line for line in path.read_text().splitlines()
    if not line.startswith(("WAZUH_ADMIN_PASSWORD=", "WAZUH_API_PASSWORD=", "SOAR_WEBHOOK_TOKEN="))
]
lines.extend((
    f"WAZUH_ADMIN_PASSWORD={os.environ['WAZUH_ADMIN_PASSWORD']}",
    f"WAZUH_API_PASSWORD={os.environ['WAZUH_API_PASSWORD']}",
    f"SOAR_WEBHOOK_TOKEN={os.environ['SOAR_WEBHOOK_TOKEN']}",
))
path.write_text("\n".join(lines) + "\n")
PY
chmod 600 .env

mkdir -p vendor
docker network inspect adv-soar-internal >/dev/null 2>&1 || \
  docker network create --internal adv-soar-internal
if [ ! -d vendor/wazuh-docker ]; then
  git clone --depth 1 -b "${WAZUH_VERSION}" https://github.com/wazuh/wazuh-docker.git vendor/wazuh-docker
else
  cloned_tag="$(git -C vendor/wazuh-docker describe --tags --exact-match 2>/dev/null || true)"
  if [ -n "$cloned_tag" ] && [ "$cloned_tag" != "$WAZUH_VERSION" ]; then
    echo "Warning: vendor/wazuh-docker is at $cloned_tag, expected $WAZUH_VERSION." >&2
  fi
fi

W=vendor/wazuh-docker/single-node
cp docker-compose.override.yml "$W/docker-compose.override.yml"
cat > "$W/.env" <<EOF
WAZUH_AGENT_BIND_IP=${WAZUH_AGENT_BIND_IP}
WAZUH_MANAGER_PORT=${WAZUH_MANAGER_PORT}
WAZUH_REGISTRATION_PORT=${WAZUH_REGISTRATION_PORT}
WAZUH_SYSLOG_PORT=${WAZUH_SYSLOG_PORT}
WAZUH_API_PORT=${WAZUH_API_PORT}
INDEXER_PORT=${INDEXER_PORT}
DASHBOARD_PORT=${WAZUH_DASHBOARD_PORT}
WAZUH_DASHBOARD_PORT=${WAZUH_DASHBOARD_PORT}
WAZUH_ADMIN_PASSWORD=${WAZUH_ADMIN_PASSWORD}
WAZUH_API_PASSWORD=${WAZUH_API_PASSWORD}
EOF
chmod 600 "$W/.env"

python3 - "$W/docker-compose.yml" <<'PY'
from pathlib import Path
import sys

compose = Path(sys.argv[1])
text = compose.read_text()
ports = {
    ('"1514:1514"', '"127.0.0.1:${WAZUH_MANAGER_PORT:-1514}:1514"'): '"${WAZUH_AGENT_BIND_IP:-127.0.0.1}:${WAZUH_MANAGER_PORT:-1514}:1514"',
    ('"1515:1515"', '"127.0.0.1:${WAZUH_REGISTRATION_PORT:-1515}:1515"'): '"${WAZUH_AGENT_BIND_IP:-127.0.0.1}:${WAZUH_REGISTRATION_PORT:-1515}:1515"',
    ('"514:514/udp"',): '"127.0.0.1:${WAZUH_SYSLOG_PORT:-514}:514/udp"',
    ('"55000:55000"',): '"127.0.0.1:${WAZUH_API_PORT:-55000}:55000"',
    ('"9200:9200"',): '"127.0.0.1:${INDEXER_PORT:-9200}:9200"',
    ('443:5601',): '"127.0.0.1:${WAZUH_DASHBOARD_PORT:-443}:5601"',
}
for sources, replacement in ports.items():
    if replacement in text:
        continue
    matched = next((s for s in sources if s in text), None)
    if matched is None:
        raise SystemExit(f"Expected upstream port entry not found: {sources[0]}")
    text = text.replace(matched, replacement)
compose.write_text(text)
PY

cert_dir="$W/config/wazuh_indexer_ssl_certs"
required_certs=(
  root-ca.pem admin.pem admin-key.pem
  wazuh.manager.pem wazuh.manager-key.pem
  wazuh.indexer.pem wazuh.indexer-key.pem
  wazuh.dashboard.pem wazuh.dashboard-key.pem
  root-ca-manager.pem
)
certs_complete=true
for cert in "${required_certs[@]}"; do
  [ -s "$cert_dir/$cert" ] || certs_complete=false
done
if [ "$certs_complete" != true ]; then
  mkdir -p "$cert_dir"
  if ! (cd "$W" && docker compose -f generate-indexer-certs.yml run --rm generator); then
    echo "Certificate generator returned an error; checking whether it produced every required certificate." >&2
  fi
  for cert in "${required_certs[@]}"; do
    [ -s "$cert_dir/$cert" ] || {
      echo "Required certificate was not generated: $cert_dir/$cert" >&2
      exit 1
    }
  done
fi

indexer_image="wazuh/wazuh-indexer:${WAZUH_VERSION#v}"
if ! docker image inspect "$indexer_image" >/dev/null 2>&1; then
  docker pull "$indexer_image"
fi
admin_hash=$(docker run --rm --env-file "$ROOT/.env" --entrypoint bash "$indexer_image" \
  -lc 'export JAVA_HOME=/usr/share/wazuh-indexer/jdk PATH="/usr/share/wazuh-indexer/jdk/bin:$PATH"; /usr/share/wazuh-indexer/plugins/opensearch-security/tools/hash.sh -p "$WAZUH_ADMIN_PASSWORD"' |
  python3 -c '
import re, sys
output = sys.stdin.read()
match = re.search(r"\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}", output)
if not match:
    raise SystemExit("Failed to generate the Wazuh admin password hash.")
print(match.group(0))
')

python3 - "$W/docker-compose.yml" "$W/config/wazuh_indexer/internal_users.yml" "$admin_hash" <<'PY'
from pathlib import Path
import re
import sys

compose_path, users_path = map(Path, sys.argv[1:3])
password_hash = sys.argv[3]
compose = compose_path.read_text()
if "SecretPassword" in compose:
    compose = compose.replace("SecretPassword", "${WAZUH_ADMIN_PASSWORD}")
elif "${WAZUH_ADMIN_PASSWORD}" not in compose:
    raise SystemExit("Could not locate the Wazuh indexer password entries in Compose.")
compose = compose.replace("MyS3cr37P450r.*-", "${WAZUH_API_PASSWORD}")
compose_path.write_text(compose)

users = users_path.read_text()
users, count = re.subn(
    r'(?m)(^admin:\n  hash: ")[^"]+(")',
    lambda match: match.group(1) + password_hash + match.group(2),
    users,
    count=1,
)
if count != 1:
    raise SystemExit("Could not replace the Wazuh indexer admin password hash.")
users_path.write_text(users)
PY
WAZUH_API_PASSWORD="$WAZUH_API_PASSWORD" python3 - "$W/config/wazuh_dashboard/wazuh.yml" <<'PY'
from pathlib import Path
import os
import re
import sys

path = Path(sys.argv[1])
text = path.read_text()
text, count = re.subn(
    r'(?m)^(\s*password:\s*)"[^"]*"',
    lambda m: m.group(1) + '"' + os.environ["WAZUH_API_PASSWORD"] + '"',
    text,
    count=1,
)
if count != 1:
    raise SystemExit("Could not update the Wazuh dashboard API password in wazuh.yml.")
path.write_text(text)
PY
if [ "$(uname -s)" = "Linux" ]; then
  if [ "$(id -u)" -eq 1000 ]; then
    chmod 600 "$W/config/wazuh_dashboard/wazuh.yml"
  elif chgrp 1000 "$W/config/wazuh_dashboard/wazuh.yml" 2>/dev/null || sudo chgrp 1000 "$W/config/wazuh_dashboard/wazuh.yml" 2>/dev/null; then
    chmod 640 "$W/config/wazuh_dashboard/wazuh.yml"
  fi
else
  chmod 600 "$W/config/wazuh_dashboard/wazuh.yml"
fi

touch "$W/.wazuh-lab-configured"
echo "Wazuh advanced-lab setup complete."
echo "Run: bash scripts/up.sh"
