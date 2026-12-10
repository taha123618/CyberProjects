#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Velociraptor GUI: https://127.0.0.1:$(grep -E '^VELOCIRAPTOR_GUI_PORT=' .env | cut -d= -f2- || echo 18889)"
echo "Login: admin (password in .env as VELOCIRAPTOR_PASSWORD)"
