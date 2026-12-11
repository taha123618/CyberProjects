#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/hunt-zeek-logs.py && echo "PASS py_compile scripts/hunt-zeek-logs.py"
docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

grep -q 'LabDetections' zeek-scripts/lab-detections.zeek && echo "PASS zeek script structure"

for req in .env.example .gitignore README.md docker-compose.yml config/edge-proxy.conf zeek-scripts/lab-detections.zeek scripts/hunt-zeek-logs.py; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Zeek lab validation passed."
