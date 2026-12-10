#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/ingest-and-export.py && echo "PASS py_compile scripts/ingest-and-export.py"

python3 - <<'PY'
import json, pathlib
b = json.loads(pathlib.Path("samples/lab-ioc-bundle.json").read_text(encoding="utf-8"))
assert len(b["Event"]["Attribute"]) >= 3
print("PASS json samples/lab-ioc-bundle.json")
PY

grep -q '127.0.0.1:' misp/docker-compose.override.yml && echo "PASS loopback override in misp/docker-compose.override.yml"

for req in .env.example .gitignore README.md misp/docker-compose.override.yml samples/lab-ioc-bundle.json scripts/ingest-and-export.py; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "MISP lab validation passed."
