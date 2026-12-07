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
  for k in ELASTIC_PASSWORD KIBANA_PASSWORD KIBANA_ENCRYPTION_KEY THEHIVE_SECRET VELOCIRAPTOR_PASSWORD MISP_ADMIN_PASSWORD; do
    sed_in_place "s|^$k=.*|$k=$(openssl rand -hex 20)|" .env
  done
  chmod 600 .env
  echo "Created .env. Set CAPTURE_IFACE and DOCKER_HOST_IP, then run setup.sh again."
  exit 0
fi
set -a; . ./.env; set +a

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
printf 'SOC_ROOT=%s\n' "$ROOT" > "$W/.env"
[ -s "$W/config/wazuh_indexer_ssl_certs/root-ca.pem" ] || (cd "$W" && docker compose -f generate-indexer-certs.yml run --rm generator)

M=vendor/misp-docker
cp misp/docker-compose.override.yml "$M/"
[ -f "$M/.env" ] || cp "$M/template.env" "$M/.env"
setenv() {
  sed_in_place -E "/^#? *$1=/d" "$M/.env"
  printf '%s=%s\n' "$1" "$2" >> "$M/.env"
}
setenv BASE_URL "https://localhost:8443"
setenv NGINX_HTTP_PORT 8080
setenv NGINX_HTTPS_PORT 8443
setenv ADMIN_PASSWORD "$MISP_ADMIN_PASSWORD"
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
    # GID 101 does not exist on macOS /etc/group; Docker Desktop handles bind-mount permissions
    chmod 644 "$M/ssl/key.pem"
  fi
fi
echo "Setup complete. Run scripts/up.sh"
