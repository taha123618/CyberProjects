#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

SRC="${1:-}"
if [[ -z "$SRC" ]]; then
  echo "Usage: $0 <source-filename-in-samples/>" >&2
  exit 2
fi
if [[ "$SRC" == /* || "$SRC" == *".."* || ! "$SRC" =~ ^[A-Za-z0-9._/-]+$ ]]; then
  echo "ERROR: Invalid source path (must be relative inside samples/): $SRC" >&2
  exit 2
fi
if [[ ! -e "samples/$SRC" ]]; then
  echo "ERROR: Sample not found: $LAB_DIR/samples/$SRC" >&2
  exit 1
fi

BASE="$(basename "$SRC")"
docker compose exec -T plaso /usr/bin/log2timeline.py --unattended \
  --storage-file "/data/output/${BASE}.plaso" "/data/samples/${SRC}"
docker compose exec -T plaso timeout 280 /usr/bin/psort.py --unattended \
  -o l2tcsv "/data/output/${BASE}.plaso" -w "/data/output/${BASE}.csv" \
  || echo "psort timed out or failed (storage file still written)"
echo "Artifacts written to $LAB_DIR/output/"
ls -lh "$LAB_DIR/output" | tail
