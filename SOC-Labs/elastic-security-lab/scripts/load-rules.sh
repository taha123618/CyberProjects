#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ ! -f .env ]]; then
  echo "ERROR: .env missing. Run bash scripts/setup.sh first." >&2
  exit 1
fi

ELASTIC_PASSWORD="$(grep -E '^ELASTIC_PASSWORD=' .env | head -n1 | cut -d= -f2-)"
KIBANA_PORT="$(grep -E '^KIBANA_PORT=' .env | head -n1 | cut -d= -f2-)"
KIBANA_PORT="${KIBANA_PORT:-15601}"

python3 - <<PY
import json, urllib.request, urllib.error, base64, sys

rules = json.load(open("rules/detection-rules.json", encoding="utf-8"))
auth = base64.b64encode(f"elastic:${ELASTIC_PASSWORD}".encode()).decode()
base_url = f"http://127.0.0.1:${KIBANA_PORT}/api/detection_engine/rules"

for rule in rules:
    req = urllib.request.Request(
        base_url,
        data=json.dumps(rule).encode("utf-8"),
        headers={
            "Authorization": f"Basic {auth}",
            "kbn-xsrf": "true",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            print(f"LOADED {rule['rule_id']} (HTTP {resp.status})")
    except urllib.error.HTTPError as e:
        if e.code == 409:
            print(f"EXISTS {rule['rule_id']} (already loaded)")
        else:
            print(f"ERROR {rule['rule_id']}: HTTP {e.code} {e.read().decode(errors='ignore')}", file=sys.stderr)
            sys.exit(1)
PY
