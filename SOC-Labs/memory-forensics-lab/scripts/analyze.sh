#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

DUMP="${1:-}"
if [[ -z "$DUMP" ]]; then
  echo "Usage: $0 <dump-filename-in-samples/>" >&2
  exit 2
fi
if [[ ! "$DUMP" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "ERROR: Invalid dump filename (use a basename inside samples/): $DUMP" >&2
  exit 2
fi
if [[ ! -f "samples/$DUMP" ]]; then
  echo "ERROR: Sample file not found: $LAB_DIR/samples/$DUMP" >&2
  exit 1
fi

docker compose exec -T volatility bash -lc '
  set -euo pipefail
  D="/forensics/samples/$1"
  O="/forensics/output"
  mkdir -p "$O"
  echo "=== windows.info ===" ; vol -f "$D" windows.info > "$O/info.txt" 2>&1 || true
  echo "=== pslist ===" ; vol -f "$D" windows.pslist > "$O/pslist.txt" 2>&1 || true
  echo "=== pstree ===" ; vol -f "$D" windows.pstree > "$O/pstree.txt" 2>&1 || true
  echo "=== netscan ===" ; vol -f "$D" windows.netscan > "$O/netscan.txt" 2>&1 || true
  echo "=== cmdline ===" ; vol -f "$D" windows.cmdline > "$O/cmdline.txt" 2>&1 || true
  echo "=== malfind ===" ; vol -f "$D" windows.malfind > "$O/malfind.txt" 2>&1 || true
  ls -l "$O"
' -- "$DUMP"
echo "Analysis artifacts written to $LAB_DIR/output/"
