#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

curl --fail --show-error --retry 20 --retry-delay 2 http://127.0.0.1:18094/
docker exec pentest-linux-audit-target id
docker exec pentest-linux-audit-target sh -c 'test -r /etc/passwd && test ! -w /etc/passwd'
docker inspect pentest-linux-audit-target |
  python3 -c 'import json,sys; c=json.load(sys.stdin)[0]["HostConfig"]; print("ReadonlyRootfs:", c["ReadonlyRootfs"]); print("CapDrop:", c["CapDrop"])'
