#!/usr/bin/env bash
# Create a permission-restricted backup archive of rules, lists, config templates, secrets, and PKI.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p backups
chmod 700 backups
STAMP=$(date -u +"%Y%m%dT%H%M%SZ")
ARCHIVE="backups/enterprise-soc-backup-${STAMP}.tar.gz"

items=(wazuh/rules wazuh/lists wazuh/config wazuh/integrations)
for opt in .env secrets certs; do
  [ -e "$opt" ] && items+=("$opt")
done

umask 077
tar -czf "$ARCHIVE" "${items[@]}"
chmod 600 "$ARCHIVE"
echo "Created restricted backup archive: $ARCHIVE (mode 600)"
