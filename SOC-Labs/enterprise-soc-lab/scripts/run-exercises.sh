#!/usr/bin/env bash
set -euo pipefail

TARGET="${WAZUH_ENT_TARGET_CONTAINER:-wazuh-ent-target}"
SOAR="${WAZUH_ENT_SOAR_CONTAINER:-wazuh-ent-soar}"
REDTEAM="${WAZUH_ENT_REDTEAM_CONTAINER:-wazuh-ent-redteam}"
IOC_FILE="/tmp/ent_ioc_payload.sh"

if [ "${1:-}" = "--cleanup" ]; then
  docker exec "$TARGET" rm -f "$IOC_FILE"
  echo "Removed $IOC_FILE from $TARGET"
  exit 0
fi

[ "${1:-}" = "--yes" ] || {
  echo "Usage: $0 --yes | --cleanup   (isolated lab only)" >&2
  exit 1
}
[ "${WAZUH_ENT_AUTHORIZED:-}" = "I_OWN_THIS_LAB" ] || {
  echo "Set WAZUH_ENT_AUTHORIZED=I_OWN_THIS_LAB before running these exercises." >&2
  exit 1
}

echo "[1/3] Volatile drop & CDB SHA-256 hash IOC ($IOC_FILE)"
docker exec "$TARGET" bash -lc "printf '# Wazuh enterprise lab benign IOC test payload\n' > '$IOC_FILE' && chmod 755 '$IOC_FILE'"

echo "[2/3] Hardened web command-injection probe ($REDTEAM -> $TARGET) + Suricata IOC IP traffic"
docker exec "$REDTEAM" bash -lc '
curl -s -o /dev/null "http://wazuh-ent-target/?cmd=/bin/sh" || true
'
docker exec "$TARGET" bash -lc '
curl -sS -m 5 -A "wazuh-ent-nids-test" http://testmynids.org/uid/index.html >/dev/null 2>&1 || true
curl -s -m 2 http://198.51.100.42/ >/dev/null 2>&1 || true
curl -s -m 2 http://203.0.113.99/ >/dev/null 2>&1 || true
'

echo "[3/3] Key-only SSH brute-force burst ($REDTEAM -> labops@$TARGET) + mTLS SOAR webhook log"
docker exec "$REDTEAM" bash -lc '
ssh-keygen -t ed25519 -N "" -f /tmp/wrong_key -q
for i in $(seq 1 10); do
  ssh -i /tmp/wrong_key -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 labops@wazuh-ent-target true >/dev/null 2>&1 || true
done
rm -f /tmp/wrong_key /tmp/wrong_key.pub
'
sleep 5
echo "Latest mTLS SOAR webhook payloads:"
docker exec "$SOAR" cat /data/webhooks.jsonl 2>/dev/null | tail -n 5 || echo "(no webhooks logged yet; verify configure-lab.sh was run)"

echo "Exercises complete. Clean up with: bash scripts/run-exercises.sh --cleanup"
