#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

port="${GRAYLOG_WEB_PORT:-19002}"
curl --fail --silent --show-error "http://127.0.0.1:${port}/api/system/lbstatus" | grep -q ALIVE
echo "PASS Graylog API reported ALIVE on 127.0.0.1:${port}"

python3 - <<'PY'
import json, socket
payload = json.dumps({
    "version": "1.1",
    "host": "lab-web-01.local",
    "short_message": "Failed password for invalid user admin from 198.51.100.42 port 55120 ssh2",
    "level": 4,
    "_mitre_technique": "T1110",
}).encode("utf-8")
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.sendto(payload, ("127.0.0.1", 12201))
sock.close()
print("PASS emitted synthetic GELF UDP security event to 127.0.0.1:12201")
PY
