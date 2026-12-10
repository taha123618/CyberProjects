#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d --build
echo "Sigma & YARA hunting container running. Execute hunts via:"
echo "  docker exec sigma-yara-hunter yara -r /lab/rules/yara/lab_threats.yar /lab/samples/generated"
echo "  python3 scripts/run-hunt.py"
