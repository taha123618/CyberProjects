#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

mkdir -p samples output
[[ -f .env ]] || cp .env.example .env
chmod 600 .env

echo "Memory forensics lab initialized."
echo "Optional: fetch a public sample dump with: bash scripts/fetch-sample.sh"
echo "WARNING: sample dumps may be malware-infected. Analyze only in this isolated lab; never execute extracted binaries."
