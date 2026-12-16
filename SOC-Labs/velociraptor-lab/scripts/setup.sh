#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p etc datastore output
[[ -f .env ]] || cp .env.example .env
if grep -qE '^VELOCIRAPTOR_PASSWORD=$' .env; then
  sed -i.bak "s|^VELOCIRAPTOR_PASSWORD=$|VELOCIRAPTOR_PASSWORD=$(openssl rand -hex 20)|" .env && rm -f .env.bak
fi
chmod 600 .env
echo "Velociraptor lab initialized (.env mode 600)."
