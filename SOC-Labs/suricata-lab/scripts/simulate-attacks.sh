#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" != "--yes" || "${SURICATA_LAB_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]]; then
  echo "Usage: SURICATA_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-attacks.sh --yes" >&2
  exit 1
fi

echo "[1/5] Scanner User-Agent probe (SID 2000101)"
docker exec suricata-lab-traffic curl -s -o /dev/null -A "lab-scanner/1.0" "http://victim-web/" || true
echo "[2/5] Path traversal probe (SID 2000102)"
docker exec suricata-lab-traffic curl -s -o /dev/null --path-as-is "http://victim-web/../../etc/passwd" || true
echo "[3/5] SQLi UNION SELECT probe (SID 2000103)"
docker exec suricata-lab-traffic curl -s -o /dev/null "http://victim-web/search?q=1%20UNION%20SELECT%201,2" || true
echo "[4/5] Command injection probe (SID 2000104)"
docker exec suricata-lab-traffic curl -s -o /dev/null "http://victim-web/ping?host=127.0.0.1;whoami" || true
echo "[5/5] Simulated C2 beacon POST (SID 2000105)"
docker exec suricata-lab-traffic curl -s -o /dev/null -X POST -d "id=lab-host" "http://victim-web/c2/checkin" || true

sleep 2
echo "=== Suricata Alert Summary (logs/eve.json) ==="
python3 - <<'PY'
import json, pathlib
p = pathlib.Path("logs/eve.json")
alerts = []
if p.exists():
    for line in p.read_text(encoding="utf-8", errors="ignore").splitlines():
        try:
            obj = json.loads(line)
        except Exception:
            continue
        if obj.get("event_type") == "alert":
            a = obj["alert"]
            alerts.append((a.get("signature_id"), a.get("signature"), obj.get("src_ip"), obj.get("dest_ip")))
for sid, sig, src, dst in alerts[-10:]:
    print(f"SID {sid}: {sig} ({src} -> {dst})")
print(f"Total alerts recorded: {len(alerts)}")
PY
