#!/usr/bin/env bash
set -euo pipefail

SOC_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$SOC_ROOT"

validators=()
while IFS= read -r -d '' validator; do
  validators+=("$validator")
done < <(find . -mindepth 3 -type f -path '*/scripts/validate.sh' -print0 | sort -z)

if ((${#validators[@]} == 0)); then
  echo "FAIL no SOC lab validators found" >&2
  exit 1
fi

failed=0
for validator in "${validators[@]}"; do
  lab_dir="$(cd "$(dirname "$(dirname "$validator")")" && pwd)"
  echo "=== ${lab_dir#$SOC_ROOT/} ==="
  if (cd "$lab_dir" && bash scripts/validate.sh); then
    echo "PASS ${lab_dir#$SOC_ROOT/}"
  else
    echo "FAIL ${lab_dir#$SOC_ROOT/}" >&2
    failed=1
  fi
done

if ((failed != 0)); then
  exit 1
fi

echo "All $(( ${#validators[@]} )) SOC lab validators passed."
