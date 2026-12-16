#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "LocalStack AWS Emulator: http://127.0.0.1:${LOCALSTACK_PORT:-24566}"
echo "Container Audit Target:  http://127.0.0.1:${CONTAINER_TARGET_PORT:-28092}"
