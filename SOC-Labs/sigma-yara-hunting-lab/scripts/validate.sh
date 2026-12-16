#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/run-hunt.py && echo "PASS py_compile scripts/run-hunt.py"
python3 scripts/run-hunt.py && echo "PASS offline Sigma hunt evaluation"
docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

grep -q 'rule Lab_Suspicious_Webshell_Marker' rules/yara/lab_threats.yar && echo "PASS YARA rule markers"

for req in .env.example .gitignore README.md Dockerfile docker-compose.yml rules/yara/lab_threats.yar samples/sample-events.jsonl; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Sigma & YARA hunting lab validation passed."
