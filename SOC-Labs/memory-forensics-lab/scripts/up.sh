#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d --build
echo "Memory forensics lab running (container: memory-forensics-volatility)."
echo "Run analysis: docker compose exec volatility vol -f /forensics/samples/<dump> <plugin>"
