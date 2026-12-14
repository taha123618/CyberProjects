#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Portable Bash 3.2+ lab enumeration (avoids Bash 4+ mapfile on macOS).
labs=()
while IFS= read -r validator; do
  labs+=("$(dirname "$(dirname "$validator")")")
done < <(find "$ROOT/SOC-Labs" -mindepth 3 -maxdepth 4 -type f -path '*/scripts/validate.sh' | sort)

while IFS= read -r readme; do
  dir="$(dirname "$readme")"
  base="$(basename "$dir")"
  case "$base" in
    scripts|toolkit) continue ;;
  esac
  labs+=("$dir")
done < <(find "$ROOT/Penetration-Testing-Labs" -mindepth 2 -maxdepth 2 -type f -name 'README.md' | sort)

count="${#labs[@]}"
if [[ "$count" -eq 0 ]]; then
  echo "No labs found." >&2
  exit 1
fi

idx=$((RANDOM % count))
lab="${labs[$idx]}"
rel="${lab#"$ROOT"/}"

echo "Lab of the day: $rel"
echo "Read:  $rel/README.md"
if [[ "$rel" == SOC-Labs/* ]]; then
  echo "Start: cd \"$rel\" && bash scripts/validate.sh && bash scripts/setup.sh && bash scripts/up.sh"
elif [[ -f "$lab/docker-compose.yml" ]]; then
  lab_name="$(basename "$lab")"
  echo "Start: bash Penetration-Testing-Labs/scripts/manage-lab.sh up $lab_name"
else
  echo "Start: follow VM/host prerequisites in $rel/README.md"
fi
