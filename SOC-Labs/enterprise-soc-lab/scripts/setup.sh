#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

for command in docker git openssl python3 ssh-keygen; do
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
    WAZUH_VERSION|WAZUH_AGENT_BIND_IP|WAZUH_DASHBOARD_PORT|WAZUH_MANAGER_PORT|WAZUH_REGISTRATION_PORT|WAZUH_SYSLOG_PORT|WAZUH_API_PORT|INDEXER_PORT|WAZUH_ADMIN_PASSWORD|WAZUH_API_PASSWORD|WAZUH_REGISTRATION_PASSWORD|SOAR_WEBHOOK_TOKEN) ;;
    *) echo "Unsupported setting in .env: $key" >&2; exit 1 ;;
  esac
  if { [ "$key" = WAZUH_ADMIN_PASSWORD ] || [ "$key" = WAZUH_API_PASSWORD ] || [ "$key" = WAZUH_REGISTRATION_PASSWORD ] || [ "$key" = SOAR_WEBHOOK_TOKEN ]; } && [ -z "$value" ]; then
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
validate_password WAZUH_REGISTRATION_PASSWORD "${WAZUH_REGISTRATION_PASSWORD:-}"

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

gen_password() {
  python3 -c '
import secrets
chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!._-"
while True:
    pw = "".join(secrets.choice(chars) for _ in range(20))
    if (any(c.isupper() for c in pw) and any(c.islower() for c in pw) and
        any(c.isdigit() for c in pw) and any(c in "!._-" for c in pw)):
        print(pw)
        break
'
}
[ -n "${WAZUH_ADMIN_PASSWORD:-}" ] || WAZUH_ADMIN_PASSWORD=$(gen_password)
[ -n "${WAZUH_API_PASSWORD:-}" ] || WAZUH_API_PASSWORD=$(gen_password)
[ -n "${WAZUH_REGISTRATION_PASSWORD:-}" ] || WAZUH_REGISTRATION_PASSWORD=$(gen_password)
[ -n "${SOAR_WEBHOOK_TOKEN:-}" ] || SOAR_WEBHOOK_TOKEN=$(openssl rand -hex 24)

python3 - "$WAZUH_ADMIN_PASSWORD" "$WAZUH_API_PASSWORD" "$WAZUH_REGISTRATION_PASSWORD" "$SOAR_WEBHOOK_TOKEN" <<'PY'
from pathlib import Path
import sys

admin_pw, api_pw, reg_pw, soar_tok = sys.argv[1:5]
lines = Path(".env").read_text().splitlines()
updates = {
    "WAZUH_ADMIN_PASSWORD": admin_pw,
    "WAZUH_API_PASSWORD": api_pw,
    "WAZUH_REGISTRATION_PASSWORD": reg_pw,
    "SOAR_WEBHOOK_TOKEN": soar_tok,
}
out = []
for line in lines:
    key, sep, _ = line.partition("=")
    if sep and key in updates:
        out.append(f"{key}={updates[key]}")
    else:
        out.append(line)
Path(".env").write_text("\n".join(out) + "\n")
PY
chmod 600 .env

# Generate secret files and internal mTLS PKI outside Git
umask 077
mkdir -p secrets certs/ca certs/soar certs/manager
printf '%s\n' "$SOAR_WEBHOOK_TOKEN" > secrets/soar_token
printf '%s\n' "$WAZUH_REGISTRATION_PASSWORD" > secrets/authd.pass
if [ ! -f secrets/redteam_id_ed25519 ]; then
  ssh-keygen -t ed25519 -N "" -C "enterprise-redteam@lab" -f secrets/redteam_id_ed25519 >/dev/null
fi
if [ ! -f certs/ca/ca.crt ] || [ ! -f certs/soar/soar.crt ] || [ ! -f certs/manager/manager-client.crt ]; then
  cat > certs/ca/ca.ext <<'EXT'
[req]
distinguished_name=dn
x509_extensions=v3_ca
prompt=no
[dn]
CN=Enterprise-SOC-Internal-CA
[v3_ca]
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid:always,issuer
basicConstraints=critical,CA:TRUE
keyUsage=critical,digitalSignature,cRLSign,keyCertSign
EXT
  openssl req -x509 -newkey rsa:4096 -nodes -days 825 -sha256 \
    -config certs/ca/ca.ext -keyout certs/ca/ca.key -out certs/ca/ca.crt 2>/dev/null

  openssl req -newkey rsa:2048 -nodes \
    -subj "/CN=wazuh-ent-soar" \
    -keyout certs/soar/soar.key -out certs/soar/soar.csr 2>/dev/null
  cat > certs/soar/soar.ext <<'EXT'
basicConstraints=critical,CA:FALSE
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid,issuer
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=DNS:wazuh-ent-soar,DNS:localhost,IP:127.0.0.1
EXT
  openssl x509 -req -in certs/soar/soar.csr -CA certs/ca/ca.crt -CAkey certs/ca/ca.key \
    -CAcreateserial -out certs/soar/soar.crt -days 365 -sha256 -extfile certs/soar/soar.ext 2>/dev/null
  cp certs/ca/ca.crt certs/soar/ca.crt
  rm -f certs/soar/soar.csr certs/soar/soar.ext

  openssl req -newkey rsa:2048 -nodes \
    -subj "/CN=wazuh.manager" \
    -keyout certs/manager/manager-client.key -out certs/manager/manager-client.csr 2>/dev/null
  cat > certs/manager/manager-client.ext <<'EXT'
basicConstraints=critical,CA:FALSE
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid,issuer
keyUsage=critical,digitalSignature
extendedKeyUsage=clientAuth
EXT
  openssl x509 -req -in certs/manager/manager-client.csr -CA certs/ca/ca.crt -CAkey certs/ca/ca.key \
    -CAcreateserial -out certs/manager/manager-client.crt -days 365 -sha256 -extfile certs/manager/manager-client.ext 2>/dev/null
  cp certs/ca/ca.crt certs/manager/ca.crt
  rm -f certs/ca/ca.ext certs/manager/manager-client.csr certs/manager/manager-client.ext
fi

# Grant read access to non-root soar UID 10001 inside container without exposing secret keys world-wide on Linux
if [ "$(uname -s)" = "Linux" ]; then
  sudo chgrp 10001 secrets certs certs/soar secrets/soar_token certs/soar/soar.key
  chmod 710 secrets certs certs/soar
  chmod 640 secrets/soar_token certs/soar/soar.key
else
  chmod 600 secrets/soar_token certs/soar/soar.key
fi
chmod 644 secrets/redteam_id_ed25519.pub certs/soar/ca.crt certs/soar/soar.crt

docker network inspect enterprise-siem-internal >/dev/null 2>&1 || \
  docker network create --internal enterprise-siem-internal

if [ ! -d vendor/wazuh-docker/.git ]; then
  mkdir -p vendor
  git clone --depth 1 --branch "$WAZUH_VERSION" \
    https://github.com/wazuh/wazuh-docker.git vendor/wazuh-docker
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
    echo "Certificate generator returned an error; verifying output files." >&2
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

# Enforce authd password requirement in wazuh_manager.conf before port 1515 can ever be exposed.
python3 - "$W/config/wazuh_cluster/wazuh_manager.conf" <<'PY'
from pathlib import Path
import re
import sys

conf = Path(sys.argv[1])
if conf.exists():
    text = conf.read_text(encoding="utf-8")
    updated, n = re.subn(
        r"(<auth>[\s\S]*?<use_password>)\s*no\s*(</use_password>[\s\S]*?</auth>)",
        r"\g<1>yes\g<2>",
        text,
        count=1,
    )
    if n:
        conf.write_text(updated, encoding="utf-8")
PY
chmod 640 "$W/config/wazuh_cluster/wazuh_manager.conf" 2>/dev/null || true

touch "$W/.wazuh-lab-configured"
echo "Enterprise SOC lab setup complete. Agent enrollment authd password saved in .env (WAZUH_REGISTRATION_PASSWORD)."
