#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p logs output
[[ -f .env ]] || cp .env.example .env
chmod 600 .env
echo "Honeypot lab initialized. Cowrie SSH frontend will bind to 127.0.0.1:2222."
echo "WARNING: this honeypot is intentionally weak. Run only in an isolated lab; never on a production network."
