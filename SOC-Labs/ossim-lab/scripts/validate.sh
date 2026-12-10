#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/emit-syslog.py && echo "PASS py_compile scripts/emit-syslog.py"
python3 scripts/emit-syslog.py --dry-run >/dev/null && echo "PASS dry-run syslog generator"
python3 -c 'import xml.etree.ElementTree as ET; ET.parse("config/user_directives.xml")' && echo "PASS xml config/user_directives.xml"
docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

for req in .env.example .gitignore README.md docker-compose.yml config/user_directives.xml config/lab-app-plugin.cfg scripts/emit-syslog.py; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "OSSIM lab validation passed."
