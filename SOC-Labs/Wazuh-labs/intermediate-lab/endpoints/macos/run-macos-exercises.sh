#!/usr/bin/env bash
# Harmless macOS intermediate SOC exercises. Run only on a Mac endpoint you own.
set -euo pipefail

PLIST="$HOME/Library/LaunchAgents/com.wazuh.interm.labtest.plist"

if [ "${1:-}" = "--cleanup" ]; then
  rm -f "$PLIST"
  echo "Removed $PLIST"
  exit 0
fi

[ "${1:-}" = "--yes" ] || {
  echo "Usage: $0 --yes | --cleanup   (isolated lab Mac only)" >&2
  exit 1
}
[ "${WAZUH_INTERM_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB before running these exercises." >&2
  exit 1
}

echo "[1/3] macOS LaunchAgent persistence marker (rule 100240, RunAtLoad=false)"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.wazuh.interm.labtest</string>
  <key>ProgramArguments</key><array><string>/usr/bin/true</string></array>
  <key>RunAtLoad</key><false/>
</dict>
</plist>
PLIST

echo "[2/3] Repeated local authentication failures (rule 100242)"
for _ in $(seq 1 6); do
  sudo -n true >/dev/null 2>&1 || true
  ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=1 \
    invalid_user@127.0.0.1 true >/dev/null 2>&1 || true
done

echo "[3/3] Connection probe to CDB test IP 198.51.100.42"
curl -s -m 2 http://198.51.100.42/ >/dev/null 2>&1 || true

echo "macOS exercises complete. Clean up with: bash $0 --cleanup"
