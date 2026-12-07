#!/usr/bin/env bash
# Create a verified, permission-restricted backup archive + SHA-256 manifest.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p backups
chmod 700 backups
STAMP=$(date -u +"%Y%m%dT%H%M%SZ")
ARCHIVE="backups/enterprise-soc-backup-${STAMP}.tar.gz"
MANIFEST="${ARCHIVE}.sha256"

items=(wazuh/rules wazuh/lists wazuh/config wazuh/integrations)
for opt in .env secrets certs; do
  [ -e "$opt" ] && items+=("$opt")
done

umask 077
tar -czf "$ARCHIVE" "${items[@]}"
tar -tzf "$ARCHIVE" >/dev/null
chmod 600 "$ARCHIVE"

python3 - "$ARCHIVE" "$MANIFEST" <<'PY'
import hashlib
from pathlib import Path
import sys

arch = Path(sys.argv[1])
manifest = Path(sys.argv[2])
digest = hashlib.sha256(arch.read_bytes()).hexdigest()
manifest.write_text(f"{digest}  {arch.name}\n", encoding="utf-8")
PY
chmod 600 "$MANIFEST"
echo "Created verified backup: $ARCHIVE (SHA-256 manifest: $MANIFEST, mode 600)"
