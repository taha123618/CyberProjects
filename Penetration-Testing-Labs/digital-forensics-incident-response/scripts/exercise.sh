#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$lab/evidence"
docker exec pentest-dfir-app sh -lc \
  'mkdir -p /tmp/lab-evidence && printf "synthetic-incident-marker\n" >/tmp/lab-evidence/marker.txt && sha256sum /tmp/lab-evidence/marker.txt'
docker cp pentest-dfir-app:/tmp/lab-evidence/marker.txt "$lab/evidence/marker.txt"
python3 "$lab/scripts/build_timeline.py" "$lab/samples/incident-events.jsonl" "$lab/evidence/timeline.csv"
shasum -a 256 "$lab/evidence/marker.txt" "$lab/evidence/timeline.csv"
