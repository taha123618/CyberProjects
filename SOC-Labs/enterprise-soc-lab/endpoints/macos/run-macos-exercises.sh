#!/usr/bin/env bash
# Simulate benign macOS enterprise SOC telemetry on an enrolled macOS Wazuh agent.
set -euo pipefail

TMP_IOC="/tmp/ent_ioc_payload.sh"
SHARED_DROP="/Users/Shared/ent_lab_drop.sh"
PLIST="$HOME/Library/LaunchAgents/com.wazuh.ent.labtest.plist"

if [ "${1:-}" = "--cleanup" ]; then
  rm -f "$TMP_IOC" "$SHARED_DROP" "$PLIST"
  echo "Cleaned up enterprise macOS test artifacts."
  exit 0
fi

[ "${1:-}" = "--yes" ] || {
  echo "Usage: $0 --yes | --cleanup   (isolated lab Mac only)" >&2
  exit 1
}
[ "${WAZUH_ENT_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set WAZUH_ENT_AUTHORIZED=I_OWN_THIS_LAB before running these exercises." >&2
  exit 1
}

echo "[1/5] Dropping benign CDB-listed IOC payload in /tmp (rules 100403, 100404)..."
printf '# Wazuh enterprise lab benign IOC test payload\n' > "$TMP_IOC"
chmod 644 "$TMP_IOC"

echo "[2/5] Dropping benign script marker in /Users/Shared (rule 100430)..."
cat <<'SH' > "$SHARED_DROP"
#!/usr/bin/env bash
echo "wazuh_ent_lab_shared_drop"
SH
chmod 644 "$SHARED_DROP"

echo "[3/5] Dropping benign LaunchAgent plist (RunAtLoad=false) (rule 100431)..."
mkdir -p "$(dirname "$PLIST")"
cat <<'XML' > "$PLIST"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.wazuh.ent.labtest</string>
  <key>ProgramArguments</key><array><string>/usr/bin/true</string></array>
  <key>RunAtLoad</key><false/>
</dict>
</plist>
XML

echo "[4/5] Generating benign local auth failure burst (rule 100432)..."
for _ in 1 2 3 4 5 6; do
  dscl . -authonly "$USER" "definitely-wrong-lab-password" >/dev/null 2>&1 || true
done

echo "[5/5] Sending harmless HTTP probe to TEST-NET-2 IOC IP 198.51.100.42..."
curl -m 2 -s http://198.51.100.42 >/dev/null || true

echo "Done. Inspect Dashboard and mTLS SOAR webhooks for rules 100403, 100404, 100430-100432."
echo "Run 'bash $0 --cleanup' when finished."
