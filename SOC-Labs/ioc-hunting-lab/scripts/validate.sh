#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/scan.py && echo "PASS py_compile scripts/scan.py"

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

for req in .env.example .gitignore README.md Dockerfile docker-compose.yml config/iocs.txt scripts/scan.py samples/clean.log samples/malicious.log; do
  test -f "$req" && echo "PASS test -f $req"
done

# Clean sample must produce zero hits
clean_hits=$(python3 scripts/scan.py --log samples/clean.log --iocs config/iocs.txt | grep -c '\[MATCH\]' || true)
if [ "$clean_hits" -ne 0 ]; then
  echo "FAIL clean sample produced $clean_hits hit(s)" >&2
  exit 1
fi
echo "PASS clean sample found 0 IOCs"

# Malicious sample must produce at least 5 hits
mal_hits=$(python3 scripts/scan.py --log samples/malicious.log --iocs config/iocs.txt | grep -c '\[MATCH\]' || true)
if [ "$mal_hits" -lt 5 ]; then
  echo "FAIL malicious sample produced only $mal_hits hit(s)" >&2
  exit 1
fi
echo "PASS malicious sample found $mal_hits IOCs"

echo "IOC hunting lab validation passed."
