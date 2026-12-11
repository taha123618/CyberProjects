#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Honeypot lab running. SSH frontend: ssh -p 2222 root@127.0.0.1 (weak passwords in config/userdb.txt)"
echo "Logs: docker compose exec cowrie tail -f /cowrie/cowrie-git/var/log/cowrie/cowrie.json"
