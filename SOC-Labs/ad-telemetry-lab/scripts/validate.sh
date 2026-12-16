#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for s in scripts/*.sh; do
  bash -n "$s"
  echo "PASS bash -n $s"
done

python3 -m py_compile scripts/replay_ad_telemetry.py
python3 scripts/replay_ad_telemetry.py
echo "PASS AD telemetry replay offline self-test"

python3 - <<'PY'
import xml.etree.ElementTree as ET
for path in ("config/sysmon-ad-config.xml", "config/wef-ad-subscription.xml"):
    ET.parse(path)
    print(f"PASS XML parse {path}")
PY

for f in .env.example .gitignore Makefile README.md docker-compose.yml config/fluent-bit.conf config/sysmon-ad-config.xml config/wef-ad-subscription.xml; do
  test -f "$f"
  echo "PASS test -f $f"
done

if command -v docker >/dev/null 2>&1; then
  docker compose --env-file .env.example config --quiet
  echo "PASS docker compose config"
fi

echo "Active Directory telemetry lab validation passed."
