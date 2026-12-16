#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

port="${N8N_PORT:-15678}"
curl --fail --silent --show-error "http://127.0.0.1:${port}/healthz" >/dev/null
echo "PASS n8n /healthz responded on 127.0.0.1:${port}"

docker compose exec -T enrichment-relay python3 -c '
import json, urllib.request
req = urllib.request.Request(
    "http://127.0.0.1:8088/enrich",
    data=json.dumps({"src_ip": "198.51.100.42", "rule_id": "100502"}).encode(),
    headers={"Content-Type": "application/json"},
)
with urllib.request.urlopen(req, timeout=5) as resp:
    data = json.loads(resp.read().decode())
    assert data["matched"] is True, data
    assert data["thehive_action"] == "create_case", data
print("PASS enrichment-relay matched RFC 5737 IOC 198.51.100.42")
'
