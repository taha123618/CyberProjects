#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ -f .env ]]; then
  # shellcheck disable=SC1091
  source .env
elif [[ -f .env.example ]]; then
  # shellcheck disable=SC1091
  source .env.example
else
  echo "ERROR: .env or .env.example not found." >&2
  exit 1
fi

SAMPLE_FILE="${SAMPLE_FILE:-cridex.vmem}"
if [[ ! "$SAMPLE_FILE" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "ERROR: Invalid SAMPLE_FILE name: $SAMPLE_FILE" >&2
  exit 1
fi

mkdir -p samples
OUT="samples/${SAMPLE_FILE}"
PART="${OUT}.part"

verify_sha256() {
  local expected="$1" file="$2"
  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$expected" "$file" | sha256sum -c -
  elif command -v shasum >/dev/null 2>&1; then
    printf '%s  %s\n' "$expected" "$file" | shasum -a 256 -c -
  else
    echo "ERROR: Neither sha256sum nor shasum is installed." >&2
    return 1
  fi
}

if [[ -f "$OUT" ]]; then
  echo "Verifying existing sample SHA-256: $OUT"
  verify_sha256 "${SAMPLE_SHA256}" "$OUT"
  echo "Sample verified and ready: $OUT"
  exit 0
fi

trap 'rm -f "$PART"' EXIT
echo "Downloading sample memory dump (~512 MB) to $OUT ..."
curl -fL --progress-bar "${SAMPLE_URL}" -o "$PART"

echo "Verifying SHA-256 before promoting download ..."
verify_sha256 "${SAMPLE_SHA256}" "$PART"
mv "$PART" "$OUT"
trap - EXIT

echo "Sample ready: $OUT"
echo "WARNING: this image is from a malware-infected host. Keep extracted artifacts inside this lab only."
