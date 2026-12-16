#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

curl --fail --silent --show-error "http://127.0.0.1:${JUICESHOP_PORT:-23000}/rest/admin/application-version" >/dev/null
echo "PASS Juice Shop healthy on 127.0.0.1:${JUICESHOP_PORT:-23000}"
curl --fail --silent --show-error "http://127.0.0.1:${DVWA_PORT:-28081}/login.php" >/dev/null
echo "PASS DVWA healthy on 127.0.0.1:${DVWA_PORT:-28081}"
curl --fail --silent --show-error "http://127.0.0.1:${WEBGOAT_PORT:-28080}/WebGoat/login" >/dev/null
echo "PASS WebGoat healthy on 127.0.0.1:${WEBGOAT_PORT:-28080}"
