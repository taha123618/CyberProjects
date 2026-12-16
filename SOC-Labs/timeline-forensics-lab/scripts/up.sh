#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Timeline forensics lab running (container: timeline-forensics-plaso)."
echo "Run: docker compose exec plaso log2timeline.py --version"
