#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

python3 scripts/audit_adcs_and_kerberos.py
docker compose exec -T lab-ldap ldapsearch -x -H ldap://127.0.0.1:389 -b "dc=corp,dc=lab" "(objectClass=*)" >/dev/null
echo "PASS OpenLDAP synthetic directory responded for dc=corp,dc=lab"
