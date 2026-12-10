#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p vendor output
[[ -f .env ]] || cp .env.example .env

if grep -qE '^MISP_ADMIN_PASSWORD=$' .env; then
  sed -i.bak "s|^MISP_ADMIN_PASSWORD=$|MISP_ADMIN_PASSWORD=$(openssl rand -hex 20)|" .env && rm -f .env.bak
fi
chmod 600 .env

MISP_ADMIN_PASSWORD="$(grep -E '^MISP_ADMIN_PASSWORD=' .env | head -n1 | cut -d= -f2-)"
MISP_HTTP_PORT="$(grep -E '^MISP_HTTP_PORT=' .env | head -n1 | cut -d= -f2-)"
MISP_HTTPS_PORT="$(grep -E '^MISP_HTTPS_PORT=' .env | head -n1 | cut -d= -f2-)"
MISP_COMMIT="$(grep -E '^MISP_DOCKER_COMMIT=' .env | head -n1 | cut -d= -f2-)"
MISP_HTTP_PORT="${MISP_HTTP_PORT:-18080}"
MISP_HTTPS_PORT="${MISP_HTTPS_PORT:-18443}"
MISP_COMMIT="${MISP_COMMIT:-e440a17fd5f86a6cf6df51d06ce115a223fb40f0}"

if [[ ! -d vendor/misp-docker ]]; then
  git clone https://github.com/MISP/misp-docker.git vendor/misp-docker
  git -C vendor/misp-docker checkout "$MISP_COMMIT"
fi

cp misp/docker-compose.override.yml vendor/misp-docker/docker-compose.override.yml
cp -n vendor/misp-docker/template.env vendor/misp-docker/.env || true

python3 - <<PY
import pathlib, re
envp = pathlib.Path("vendor/misp-docker/.env")
txt = envp.read_text(encoding="utf-8") if envp.exists() else ""
updates = {
    "BASE_URL": "https://127.0.0.1:${MISP_HTTPS_PORT}",
    "ADMIN_PASSWORD": "${MISP_ADMIN_PASSWORD}",
    "MISP_HTTP_PORT": "${MISP_HTTP_PORT}",
    "MISP_HTTPS_PORT": "${MISP_HTTPS_PORT}",
}
for k, v in updates.items():
    if re.search(rf'^{k}=', txt, re.M):
        txt = re.sub(rf'^{k}=.*$', f'{k}={v}', txt, flags=re.M)
    else:
        txt += f"\n{k}={v}\n"
envp.write_text(txt, encoding="utf-8")
PY
chmod 600 vendor/misp-docker/.env

mkdir -p vendor/misp-docker/ssl
if [[ ! -f vendor/misp-docker/ssl/cert.pem ]]; then
  openssl req -x509 -newkey rsa:4096 -sha256 -days 365 -nodes \
    -subj "/CN=127.0.0.1" \
    -addext "subjectAltName=IP:127.0.0.1,DNS:localhost" \
    -keyout vendor/misp-docker/ssl/key.pem \
    -out vendor/misp-docker/ssl/cert.pem
  chmod 600 vendor/misp-docker/ssl/key.pem
fi

echo "MISP lab setup complete. Start with: bash scripts/up.sh"
