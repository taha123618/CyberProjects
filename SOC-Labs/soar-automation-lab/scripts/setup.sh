#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ ! -f .env ]]; then
  umask 077
  key="$(openssl rand -hex 24)"
  sed "s|replace-with-local-random-hex-key-via-setup-sh|${key}|" .env.example > .env
  chmod 600 .env
  echo "Created .env with generated local encryption key (mode 600)."
else
  chmod 600 .env
  echo ".env already exists; permissions confirmed (mode 600)."
fi
