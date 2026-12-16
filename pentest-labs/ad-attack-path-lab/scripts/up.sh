#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Directory LDAP endpoint: ldap://127.0.0.1:${AD_LDAP_PORT:-28389} (dc=corp,dc=lab)"
