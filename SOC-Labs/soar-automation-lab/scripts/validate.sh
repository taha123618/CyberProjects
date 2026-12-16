#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for s in scripts/*.sh; do
  bash -n "$s"
  echo "PASS bash -n $s"
done

python3 -m py_compile mock-relay/server.py
echo "PASS py_compile mock-relay/server.py"

python3 -c '
import json, pathlib
wf = json.loads(pathlib.Path("workflows/misp-thehive-cortex-enrichment.json").read_text(encoding="utf-8"))
assert "nodes" in wf and len(wf["nodes"]) >= 4
print("PASS workflow JSON schema")
'

for f in .env.example .gitignore Makefile README.md docker-compose.yml workflows/misp-thehive-cortex-enrichment.json mock-relay/server.py; do
  test -f "$f"
  echo "PASS test -f $f"
done

if command -v docker >/dev/null 2>&1; then
  docker compose --env-file .env.example config --quiet
  echo "PASS docker compose config"
fi

echo "SOAR automation lab validation passed."
