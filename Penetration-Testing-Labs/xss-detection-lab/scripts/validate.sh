#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done
python3 -m py_compile scripts/scan.py && echo "PASS py_compile scripts/scan.py"
docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

for req in .env.example .gitignore README.md Dockerfile docker-compose.yml scripts/scan.py samples/clean.log samples/xss.log; do
  test -f "$req" && echo "PASS test -f $req"
done

clean_hits=$(python3 scripts/scan.py --log samples/clean.log | grep -c '\[XSS\]' || true)
if [ "$clean_hits" -ne 0 ]; then
  echo "FAIL clean sample produced $clean_hits hit(s)" >&2
  exit 1
fi
echo "PASS clean sample found 0 XSS"

xss_hits=$(python3 scripts/scan.py --log samples/xss.log | grep -c '\[XSS\]' || true)
if [ "$xss_hits" -lt 2 ]; then
  echo "FAIL xss sample produced only $xss_hits hit(s)" >&2
  exit 1
fi
echo "PASS xss sample found $xss_hits XSS"

echo "XSS detection lab validation passed."
