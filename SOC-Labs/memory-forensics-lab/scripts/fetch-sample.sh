#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

# shellcheck disable=SC1091
source .env

SAMPLE_FILE="${SAMPLE_FILE:-cridex.vmem}"
OUT="samples/${SAMPLE_FILE}"

if [[ -f "$OUT" ]]; then
  echo "Sample already present: $OUT"
  exit 0
fi

echo "Downloading sample memory dump (~512 MB) to $OUT ..."
curl -fL --progress-bar "${SAMPLE_URL}" -o "${OUT}.part"
mv "${OUT}.part" "$OUT"

echo "Verifying SHA-256 ..."
echo "${SAMPLE_SHA256}  ${OUT}" | sha256sum -c -

echo "Sample ready: $OUT"
echo "WARNING: this image is from a malware-infected host. Keep extracted artifacts inside this lab only."
