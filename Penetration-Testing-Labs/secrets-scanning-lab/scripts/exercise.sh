#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

echo "=== Secrets Scanning Lab Exercise ==="
echo "Scanning leaky sample set..."
python3 scripts/scan.py samples/leaky
echo
echo "Scanning clean sample set..."
python3 scripts/scan.py samples/clean
echo
echo "Exercise complete: review output/ reports and remediate findings."
