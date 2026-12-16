#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

curl --fail --silent --show-error "http://127.0.0.1:${DMZ_HTTP_PORT:-28082}/" >/dev/null
echo "PASS DMZ gateway reachable on 127.0.0.1:${DMZ_HTTP_PORT:-28082}"

if docker compose exec -T dmz-gateway nc -z -w 2 vault-db 5432 2>/dev/null; then
  echo "FAIL segmentation broken: dmz-gateway should not reach vault-db directly" >&2
  exit 1
fi
echo "PASS segmentation enforced: dmz-gateway cannot reach vault-db directly"

docker compose exec -T corp-pivot-host nc -z -w 2 vault-db 5432
echo "PASS corp-pivot-host reaches vault-db:5432 over vault_internal"
