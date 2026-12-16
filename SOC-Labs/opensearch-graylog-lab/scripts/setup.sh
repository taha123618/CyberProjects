#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ ! -f .env ]]; then
  umask 077
  secret="$(openssl rand -hex 48)"
  admin_pass="LabGraylog-$(openssl rand -hex 8)!"
  admin_sha2="$(printf '%s' "$admin_pass" | shasum -a 256 | awk '{print $1}')"
  sed \
    -e "s|replace-with-random-64-char-secret-via-setup-sh|${secret}|" \
    -e "s|replace-with-sha256-of-local-lab-password|${admin_sha2}|" \
    .env.example > .env
  chmod 600 .env
  echo "Created .env (mode 600). Local Graylog admin user: admin | password: ${admin_pass}"
else
  chmod 600 .env
  echo ".env already exists; permissions confirmed (mode 600)."
fi
