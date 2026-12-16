#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" != "--yes" || "${ELASTIC_LAB_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]]; then
  echo "Usage: ELASTIC_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-telemetry.sh --yes" >&2
  exit 1
fi

mkdir -p logs
OUT="logs/endpoint-events.jsonl"
python3 - <<'PY' > "$OUT"
import datetime, json

now = datetime.datetime.now(datetime.timezone.utc)
events = []
for i in range(6):
    ts = (now + datetime.timedelta(seconds=i * 3)).isoformat().replace("+00:00", "Z")
    events.append({
        "@timestamp": ts,
        "event": {"category": ["authentication"], "outcome": "failure", "action": "ssh_login"},
        "service": {"name": "sshd"},
        "host": {"name": "lab-linux-01"},
        "source": {"ip": "198.51.100.25"},
        "user": {"name": f"invalid_user_{i}"},
        "message": f"Failed password for invalid user invalid_user_{i} from 198.51.100.25 port 5210{i} ssh2",
    })

ts_ps = (now + datetime.timedelta(seconds=25)).isoformat().replace("+00:00", "Z")
events.append({
    "@timestamp": ts_ps,
    "event": {"category": ["process"], "outcome": "success", "action": "start"},
    "host": {"name": "lab-win-01"},
    "user": {"name": "labuser"},
    "process": {
        "name": "powershell.exe",
        "command_line": "powershell.exe -NoP -NonI -EncodedCommand VwByAGkAdABlAC0ASABvAHMAdAAgACcAbABhAGIAJwA=",
        "parent": {"name": "cmd.exe"},
    },
    "message": "Simulated encoded PowerShell execution for Elastic Security detection lab",
})

ts_cron = (now + datetime.timedelta(seconds=35)).isoformat().replace("+00:00", "Z")
events.append({
    "@timestamp": ts_cron,
    "event": {"category": ["file"], "outcome": "success", "action": "creation"},
    "host": {"name": "lab-linux-01"},
    "user": {"name": "root"},
    "file": {"path": "/etc/cron.d/lab_persistence_test", "name": "lab_persistence_test"},
    "message": "Simulated cron persistence drop in /etc/cron.d/lab_persistence_test",
})

for ev in events:
    print(json.dumps(ev))
PY

echo "Wrote $(wc -l < "$OUT") ECS telemetry events to $OUT (Filebeat ships them automatically)."
