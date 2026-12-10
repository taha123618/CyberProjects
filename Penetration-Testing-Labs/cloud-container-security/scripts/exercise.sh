#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

curl --fail --show-error http://127.0.0.1:18092/
docker inspect pentest-cloud-sample |
  python3 -c 'import json,sys; d=json.load(sys.stdin)[0]; print("ReadonlyRootfs:", d["HostConfig"]["ReadonlyRootfs"]); print("CapDrop:", d["HostConfig"]["CapDrop"]); print("SecurityOpt:", d["HostConfig"]["SecurityOpt"])'
