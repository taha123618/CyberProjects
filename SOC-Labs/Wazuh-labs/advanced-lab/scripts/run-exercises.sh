#!/usr/bin/env bash
set -euo pipefail

TARGET="${WAZUH_ADV_TARGET_CONTAINER:-wazuh-adv-target}"
SOAR="${WAZUH_ADV_SOAR_CONTAINER:-wazuh-adv-soar}"
REDTEAM="${WAZUH_ADV_REDTEAM_CONTAINER:-wazuh-adv-redteam}"
IOC_FILE="/tmp/adv_ioc_payload.sh"

if [ "${1:-}" = "--cleanup" ]; then
  docker exec "$TARGET" rm -f "$IOC_FILE"
  echo "Removed $IOC_FILE from $TARGET"
  exit 0
fi

[ "${1:-}" = "--yes" ] || {
  echo "Usage: $0 --yes | --cleanup   (isolated lab only)" >&2
  exit 1
}
[ "${WAZUH_ADV_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set WAZUH_ADV_AUTHORIZED=I_OWN_THIS_LAB before running these exercises." >&2
  exit 1
}

echo "[1/3] Volatile drop & CDB SHA-256 hash IOC ($IOC_FILE)"
docker exec "$TARGET" bash -lc "printf '# Wazuh advanced lab benign IOC test payload\n' > '$IOC_FILE' && chmod 755 '$IOC_FILE'"

echo "[2/3] Web command-injection probe + Suricata IOC IP traffic ($REDTEAM -> $TARGET)"
docker exec "$REDTEAM" bash -lc '
curl -s -o /dev/null "http://wazuh-adv-target/?cmd=/bin/sh" || true
'
docker exec "$TARGET" bash -lc '
curl -sS -m 5 -A "wazuh-adv-nids-test" http://testmynids.org/uid/index.html >/dev/null 2>&1 || true
curl -s -m 2 http://198.51.100.42/ >/dev/null 2>&1 || true
curl -s -m 2 http://203.0.113.99/ >/dev/null 2>&1 || true
'

echo "[3/3] Multi-container SSH brute-force burst ($REDTEAM -> $TARGET) + SOAR webhook check"
docker exec "$REDTEAM" bash -lc '
for i in $(seq 1 10); do
  ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 \
    invalid_user@wazuh-adv-target true >/dev/null 2>&1 || true
done
'
sleep 5
echo "Latest SOAR webhook payloads:"
docker exec "$SOAR" bash -lc 'tail -n 5 /data/webhooks.jsonl 2>/dev/null || echo "(no webhooks logged yet; verify configure-lab.sh was run)"'

echo "Exercises complete. Clean up with: bash scripts/run-exercises.sh --cleanup"
