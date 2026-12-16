#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p samples output
[[ -f .env ]] || cp .env.example .env
chmod 600 .env
echo "Timeline forensics lab initialized."
echo "Place a source image or directory under samples/, then run scripts/analyze.sh <name>."
echo "WARNING: forensic images may contain malware. Analyze only in this isolated lab."
