#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
[[ -f .env ]] || bash scripts/setup.sh
docker compose up -d
echo "Companion NSM target & tcpdump recorder running. Output PCAP: $LAB_DIR/pcaps/so-lab-exercise.pcap"
