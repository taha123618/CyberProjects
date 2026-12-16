#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

curl --fail --silent --show-error "http://127.0.0.1:${LOCALSTACK_PORT:-24566}/_localstack/health" | grep -q '"iam":'
echo "PASS LocalStack IAM/S3 emulator healthy on 127.0.0.1:${LOCALSTACK_PORT:-24566}"
curl --fail --silent --show-error "http://127.0.0.1:${CONTAINER_TARGET_PORT:-28092}/" >/dev/null
echo "PASS hardened container audit target healthy on 127.0.0.1:${CONTAINER_TARGET_PORT:-28092}"
