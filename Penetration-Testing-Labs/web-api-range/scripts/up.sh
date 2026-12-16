#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "OWASP Juice Shop: http://127.0.0.1:${JUICESHOP_PORT:-23000}"
echo "DVWA:             http://127.0.0.1:${DVWA_PORT:-28081}"
echo "OWASP WebGoat:    http://127.0.0.1:${WEBGOAT_PORT:-28080}/WebGoat"
