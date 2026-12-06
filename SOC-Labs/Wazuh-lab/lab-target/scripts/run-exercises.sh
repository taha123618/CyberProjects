#!/usr/bin/env bash
set -euo pipefail

if [ "${WAZUH_LAB_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]; then
  echo "Set WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB before running this exercise."
  exit 1
fi

MARK=/etc/wazuh-lab-fim-test
echo "[1/3] FIM marker"
printf '# Wazuh lab FIM exercise %s\n' "$(date -u +%FT%TZ)" > "$MARK"

echo "[2/3] Suricata test traffic"
if ! curl -sS -m 5 http://testmynids.org/uid/index.html >/dev/null; then
  echo "The Suricata test request did not complete; verify DNS and egress for this isolated lab." >&2
fi

echo "[3/3] SSH brute-force simulation"
for i in $(seq 1 10); do
  ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 \
    invalid_user@127.0.0.1 true >/dev/null 2>&1 || true
done

echo "Done. Cleanup: rm -f $MARK"
