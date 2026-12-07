#!/usr/bin/env bash
# Verify SHA-256 integrity of an enterprise-soc-lab backup archive before restoring.
set -euo pipefail
cd "$(dirname "$0")/.."

ARCHIVE="${1:-}"
[ -n "$ARCHIVE" ] && [ -f "$ARCHIVE" ] || {
  echo "Usage: $0 <backups/enterprise-soc-backup-*.tar.gz>" >&2
  exit 1
}
MANIFEST="${ARCHIVE}.sha256"
[ -f "$MANIFEST" ] || {
  echo "Missing SHA-256 manifest: $MANIFEST" >&2
  exit 1
}

python3 - "$ARCHIVE" "$MANIFEST" <<'PY'
import hashlib
from pathlib import Path
import sys

arch = Path(sys.argv[1])
manifest = Path(sys.argv[2])
expected = manifest.read_text(encoding="utf-8").strip().split()[0]
actual = hashlib.sha256(arch.read_bytes()).hexdigest()
if actual != expected:
    raise SystemExit(f"Backup checksum mismatch! expected={expected} actual={actual}")
PY

umask 077
tar --no-same-owner -xzf "$ARCHIVE"
[ -f .env ] && chmod 600 .env
for d in secrets certs certs/ca certs/soar certs/manager; do
  [ -d "$d" ] && chmod 700 "$d"
done
echo "Verified SHA-256 checksum and restored backup from $ARCHIVE."
