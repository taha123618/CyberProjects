#!/usr/bin/env bash
# One-time preparation: kernel setting, network, secrets, upstream repos.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

sed_in_place() {
  if sed --version >/dev/null 2>&1; then
    sed -i "$@"
  else
    sed -i '' "$@"
  fi
}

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
    CAPTURE_IFACE|DOCKER_HOST_IP|WAZUH_ADMIN_PASSWORD|WAZUH_API_PASSWORD|ELASTIC_PASSWORD|KIBANA_PASSWORD|KIBANA_ENCRYPTION_KEY|THEHIVE_SECRET|VELOCIRAPTOR_PASSWORD|MISP_ADMIN_PASSWORD|MISP_API_KEY|THEHIVE_API_KEY) ;;
    *) echo "Unsupported setting in .env: $key" >&2; exit 1 ;;
  esac
  case "$value" in
    *[!A-Za-z0-9._:/@+=-]* )
      case "$key" in
        WAZUH_ADMIN_PASSWORD|WAZUH_API_PASSWORD) ;;
        *) echo "Invalid value for $key" >&2; exit 1 ;;
      esac ;;
  esac
  export "$key=$value"
done < .env

for k in ELASTIC_PASSWORD KIBANA_PASSWORD KIBANA_ENCRYPTION_KEY THEHIVE_SECRET VELOCIRAPTOR_PASSWORD MISP_ADMIN_PASSWORD; do
  if [ -z "${!k:-}" ]; then
    val="$(openssl rand -hex 20)"
    export "$k=$val"
  fi
done
if [ -z "${WAZUH_ADMIN_PASSWORD:-}" ]; then
  WAZUH_ADMIN_PASSWORD="$(openssl rand -hex 20)Aa1!"
  export WAZUH_ADMIN_PASSWORD
fi
if [ -z "${WAZUH_API_PASSWORD:-}" ]; then
  WAZUH_API_PASSWORD="$(openssl rand -hex 12)Aa1!"
  export WAZUH_API_PASSWORD
fi

python3 - <<'PY'
from pathlib import Path
import os

keys = (
    "WAZUH_ADMIN_PASSWORD",
    "WAZUH_API_PASSWORD",
    "ELASTIC_PASSWORD",
    "KIBANA_PASSWORD",
    "KIBANA_ENCRYPTION_KEY",
    "THEHIVE_SECRET",
    "VELOCIRAPTOR_PASSWORD",
    "MISP_ADMIN_PASSWORD",
)
path = Path(".env")
out = []
seen = set()
for line in path.read_text().splitlines():
    key, sep, _ = line.partition("=")
    if sep and key in keys:
        out.append(f"{key}={os.environ[key]}")
        seen.add(key)
    else:
        out.append(line)
for k in keys:
    if k not in seen:
        out.append(f"{k}={os.environ[k]}")
path.write_text("\n".join(out) + "\n")
PY
chmod 600 .env

for cmd in docker git openssl; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing required command: $cmd" >&2; exit 1; }
done
docker info >/dev/null 2>&1 || { echo "Docker daemon is not running or unreachable." >&2; exit 1; }

if [ "$(uname -s)" = "Linux" ]; then
  cur_map_count="$(sysctl -n vm.max_map_count 2>/dev/null || echo 0)"
  if [ "$cur_map_count" -lt 262144 ]; then
    echo "vm.max_map_count=262144" | sudo tee /etc/sysctl.d/99-soc-lab.conf >/dev/null
    sudo sysctl -w vm.max_map_count=262144
  fi
else
  echo "Skipping host vm.max_map_count; Docker Desktop manages Linux VM kernel settings."
fi
docker network inspect soc-net >/dev/null 2>&1 || docker network create soc-net
mkdir -p vendor pcaps suricata/logs velociraptor/etc velociraptor/datastore

[ -d vendor/wazuh-docker ] || git clone --depth 1 -b v4.14.7 https://github.com/wazuh/wazuh-docker.git vendor/wazuh-docker
MISP_COMMIT="e440a17fd5f86a6cf6df51d06ce115a223fb40f0"
[ -d vendor/misp-docker ] || git clone https://github.com/MISP/misp-docker.git vendor/misp-docker
if [ "$(git -C vendor/misp-docker rev-parse HEAD 2>/dev/null || true)" != "$MISP_COMMIT" ]; then
  (cd vendor/misp-docker && git fetch --depth 1 origin "$MISP_COMMIT" && git checkout "$MISP_COMMIT")
fi

W=vendor/wazuh-docker/single-node
cp wazuh/docker-compose.override.yml "$W/"
cat > "$W/.env" <<EOF
SOC_ROOT=${ROOT}
WAZUH_ADMIN_PASSWORD=${WAZUH_ADMIN_PASSWORD}
WAZUH_API_PASSWORD=${WAZUH_API_PASSWORD}
EOF
chmod 600 "$W/.env"
[ -s "$W/config/wazuh_indexer_ssl_certs/root-ca.pem" ] || (cd "$W" && docker compose -f generate-indexer-certs.yml run --rm generator)

indexer_image="wazuh/wazuh-indexer:4.14.7"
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

M=vendor/misp-docker
cp misp/docker-compose.override.yml "$M/"
[ -f "$M/.env" ] || cp "$M/template.env" "$M/.env"
chmod 600 "$M/.env"
setenv() {
  sed_in_place -E "/^#? *$1=/d" "$M/.env"
  printf '%s=%s\n' "$1" "$2" >> "$M/.env"
}
setenv BASE_URL "https://localhost:8443"
setenv NGINX_HTTP_PORT 8080
setenv NGINX_HTTPS_PORT 8443
setenv ADMIN_PASSWORD "$MISP_ADMIN_PASSWORD"
chmod 600 "$M/.env"
# MISP serves HTTPS only when certificates exist; its nginx runs as gid 101
if [ ! -f "$M/ssl/cert.pem" ]; then
  mkdir -p "$M/ssl"
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=localhost" \
    -addext "subjectAltName=DNS:localhost,DNS:misp-nginx,IP:127.0.0.1" \
    -keyout "$M/ssl/key.pem" -out "$M/ssl/cert.pem"
  if [ "$(uname -s)" = "Linux" ]; then
    sudo chgrp 101 "$M/ssl/key.pem"
    chmod 640 "$M/ssl/key.pem"
  else
    chmod 600 "$M/ssl/key.pem"
  fi
fi
echo "Setup complete. Run scripts/up.sh"
