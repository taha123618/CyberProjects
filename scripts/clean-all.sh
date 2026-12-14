#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

while IFS= read -r down; do
  lab="$(dirname "$(dirname "$down")")"
  echo "Cleaning SOC lab: ${lab#"$ROOT"/}"
  (cd "$lab" && bash scripts/down.sh --clean) || true
done < <(find "$ROOT/SOC-Labs" -mindepth 3 -maxdepth 4 -type f -path '*/scripts/down.sh' | sort)

while IFS= read -r compose; do
  lab_dir="$(dirname "$compose")"
  lab_name="$(basename "$lab_dir")"
  echo "Cleaning Pentest lab: Penetration-Testing-Labs/$lab_name"
  bash "$ROOT/Penetration-Testing-Labs/scripts/manage-lab.sh" down "$lab_name" || true
done < <(find "$ROOT/Penetration-Testing-Labs" -mindepth 2 -maxdepth 2 -type f -name 'docker-compose.yml' | sort)

echo "Clean complete."
