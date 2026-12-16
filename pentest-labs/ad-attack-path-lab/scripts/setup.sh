#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ ! -f .env ]]; then
  umask 077
  pass="$(openssl rand -hex 16)"
  sed "s|replace-with-random-local-password-via-setup-sh|${pass}|" .env.example > .env
  chmod 600 .env
  echo "Created .env with generated LDAP admin password (mode 600)."
else
  chmod 600 .env
fi
