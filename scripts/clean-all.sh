#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

for down in "$ROOT"/SOC-Labs/*/scripts/down.sh "$ROOT"/Penetration-Testing-Labs/*/scripts/down.sh; do
  [ -f "$down" ] || continue
  lab="$(dirname "$(dirname "$down")")"
  echo "Cleaning: $lab"
  (cd "$lab" && bash scripts/down.sh --clean) || true
done
echo "Clean complete."
