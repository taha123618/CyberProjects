#!/usr/bin/env bash
# Simulate benign macOS adversary telemetry on an enrolled macOS Wazuh agent.
set -euo pipefail

TMP_IOC="/tmp/adv_ioc_payload.sh"
SHARED_DROP="/Users/Shared/adv_lab_drop.sh"
PLIST="$HOME/Library/LaunchAgents/com.wazuh.adv.labtest.plist"

if [ "${1:-}" = "--cleanup" ]; then
  rm -f "$TMP_IOC" "$SHARED_DROP" "$PLIST"
  echo "Cleaned up advanced-lab macOS test artifacts."
  exit 0
fi

[ "${1:-}" = "--yes" ] || {
  echo "Usage: $0 --yes | --cleanup   (isolated lab Mac only)" >&2
  exit 1
}
[ "${WAZUH_ADV_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set WAZUH_ADV_AUTHORIZED=I_OWN_THIS_LAB before running these exercises." >&2
  exit 1
}

echo "[1/5] Dropping benign CDB-listed IOC payload in /tmp (rules 100300, 100301)..."
printf '# Wazuh advanced lab benign IOC test payload\n' > "$TMP_IOC"
chmod 644 "$TMP_IOC"

echo "[2/5] Dropping benign script marker in /Users/Shared (rule 100340)..."
cat <<'SH' > "$SHARED_DROP"
#!/usr/bin/env bash
echo "wazuh_adv_lab_shared_drop"
SH
chmod 644 "$SHARED_DROP"

echo "[3/5] Dropping benign LaunchAgent plist (RunAtLoad=false) (rule 100341)..."
mkdir -p "$(dirname "$PLIST")"
cat <<'XML' > "$PLIST"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.wazuh.adv.labtest</string>
  <key>ProgramArguments</key><array><string>/usr/bin/true</string></array>
  <key>RunAtLoad</key><false/>
</dict>
</plist>
XML

echo "[4/5] Generating benign local auth failure burst (rule 100342)..."
for _ in 1 2 3 4 5 6; do
  dscl . -authonly "$USER" "definitely-wrong-lab-password" >/dev/null 2>&1 || true
done

echo "[5/5] Sending harmless HTTP probe to TEST-NET-2 IOC IP 198.51.100.42..."
curl -m 2 -s http://198.51.100.42 >/dev/null || true

echo "Done. Check Wazuh Dashboard for rules 100300, 100301, 100340, 100341, 100342."
echo "Run 'bash $0 --cleanup' when finished."
