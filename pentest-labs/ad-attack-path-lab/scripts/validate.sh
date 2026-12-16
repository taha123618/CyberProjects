#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for s in scripts/*.sh; do
  bash -n "$s"
  echo "PASS bash -n $s"
done

python3 -m py_compile scripts/audit_adcs_and_kerberos.py
python3 scripts/audit_adcs_and_kerberos.py >/dev/null
echo "PASS audit_adcs_and_kerberos.py self-test"

for f in .env.example .gitignore Makefile README.md docker-compose.yml; do
  test -f "$f"
  echo "PASS test -f $f"
done

if command -v docker >/dev/null 2>&1; then
  docker compose --env-file .env.example config --quiet
  echo "PASS docker compose config"
fi

echo "ad-attack-path-lab validation passed."
