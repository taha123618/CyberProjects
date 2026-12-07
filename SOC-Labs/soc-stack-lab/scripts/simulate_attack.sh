#!/usr/bin/env bash
# Harmless detection test. Run only on a lab VM you own.
set -euo pipefail
MARK=/etc/cron.d/soc_lab_test

if [ "${1:-}" = "--cleanup" ]; then
  sudo rm -f "$MARK"
  echo "Removed $MARK"
  exit 0
fi

[ "${1:-}" = "--yes" ] || { echo "Usage: $0 --yes | --cleanup   (isolated lab VM only)" >&2; exit 1; }
[ "${SOC_LAB_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set SOC_LAB_AUTHORIZED=I_OWN_THIS_LAB before running this lab-only simulation." >&2
  exit 1
}
command -v curl >/dev/null || { echo "curl is required" >&2; exit 1; }
command -v ssh >/dev/null || { echo "ssh is required" >&2; exit 1; }
[ -d /etc/cron.d ] || { echo "Expected /etc/cron.d on a Linux lab VM." >&2; exit 1; }

echo "[1/4] FIM: marker file in /etc/cron.d (comment only, runs nothing)"
echo "# SOC lab test marker" | sudo tee "$MARK" >/dev/null
echo "[2/4] Suricata test signature"
curl -s -m 5 -A "soc-lab-nids-test" http://testmynids.org/uid/index.html >/dev/null || true
echo "[3/4] Connection attempt to MISP test IP (documentation range)"
curl -s -m 3 http://198.51.100.42/ >/dev/null || true
echo "[4/4] Failed SSH logins against localhost"
for i in $(seq 1 10); do
  ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 invalid_user@localhost true 2>/dev/null || true
done
echo "Done. Clean up with: sudo rm -f $MARK (or $0 --cleanup)"
