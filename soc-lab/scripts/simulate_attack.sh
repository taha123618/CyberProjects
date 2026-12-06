#!/usr/bin/env bash
# Harmless detection test. Run only on a lab VM you own.
set -u
[ "${1:-}" = "--yes" ] || { echo "Usage: $0 --yes   (isolated lab VM only)"; exit 1; }
[ "${SOC_LAB_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set SOC_LAB_AUTHORIZED=I_OWN_THIS_LAB before running this lab-only simulation."
  exit 1
}
command -v curl >/dev/null || { echo "curl is required"; exit 1; }
command -v ssh >/dev/null || { echo "ssh is required"; exit 1; }
MARK=/etc/cron.d/soc_lab_test
echo "[1/4] FIM: marker file in /etc/cron.d (comment only, runs nothing)"
echo "# SOC lab test marker" | sudo tee "$MARK" >/dev/null
echo "[2/4] Suricata test signature"
curl -s -m 5 http://testmynids.org/uid/index.html >/dev/null || true
echo "[3/4] Connection attempt to MISP test IP (documentation range)"
curl -s -m 3 http://198.51.100.42/ >/dev/null || true
echo "[4/4] Failed SSH logins against localhost"
for i in $(seq 1 10); do
  ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=2 invalid_user@localhost true 2>/dev/null || true
done
echo "Done. Clean up with: sudo rm -f $MARK"
