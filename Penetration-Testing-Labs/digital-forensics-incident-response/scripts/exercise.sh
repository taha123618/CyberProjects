#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$lab/evidence"
docker exec pentest-dfir-app sh -lc \
  'mkdir -p /tmp/lab-evidence && printf "synthetic-incident-marker\n" >/tmp/lab-evidence/marker.txt && sha256sum /tmp/lab-evidence/marker.txt'
docker cp pentest-dfir-app:/tmp/lab-evidence/marker.txt "$lab/evidence/marker.txt"
python3 "$lab/scripts/build_timeline.py" "$lab/samples/incident-events.jsonl" "$lab/evidence/timeline.csv"

if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$lab/evidence/marker.txt" "$lab/evidence/timeline.csv"
elif command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$lab/evidence/marker.txt" "$lab/evidence/timeline.csv"
else
  python3 - "$lab/evidence/marker.txt" "$lab/evidence/timeline.csv" <<'PY'
import hashlib, pathlib, sys
for p in sys.argv[1:]:
    h = hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()
    print(f"{h}  {p}")
PY
fi
