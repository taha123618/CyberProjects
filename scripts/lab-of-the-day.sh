#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mapfile -t labs < <(find "$ROOT/SOC-Labs" "$ROOT/Penetration-Testing-Labs" -mindepth 1 -maxdepth 1 -type d | sort)
count=${#labs[@]}
[ "$count" -gt 0 ] || { echo "No labs found."; exit 1; }
idx=$((RANDOM % count))
lab="${labs[$idx]}"
echo "Lab of the day: $lab"
echo "Read: $lab/README.md"
echo "Start: cd \"$lab\" && bash scripts/validate.sh && bash scripts/up.sh"
