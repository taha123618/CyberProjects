#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p logs
[[ -f .env ]] || cp .env.example .env
chmod 600 .env
echo "Zeek lab initialized."
