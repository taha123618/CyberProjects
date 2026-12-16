#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -d vendor/misp-docker ]] || bash scripts/setup.sh
(cd vendor/misp-docker && docker compose up -d)
echo "MISP UI: https://127.0.0.1:$(grep -E '^MISP_HTTPS_PORT=' .env | cut -d= -f2- || echo 18543)"
echo "Login: admin@admin.test (password in .env as MISP_ADMIN_PASSWORD)"
