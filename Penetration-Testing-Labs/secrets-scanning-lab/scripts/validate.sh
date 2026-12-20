#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

python3 scripts/generate-samples.py

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 -m py_compile scripts/scan.py scripts/generate-samples.py && echo "PASS py_compile scripts/scan.py scripts/generate-samples.py"

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

for req in .env.example .gitignore README.md Dockerfile docker-compose.yml scripts/scan.py scripts/generate-samples.py scripts/setup.sh samples/leaky samples/clean; do
  test -e "$req" && echo "PASS test -e $req"
done

mkdir -p output
python3 scripts/scan.py samples/leaky --out output/leaky-report.json
python3 - <<'PY'
import json
r = json.load(open("output/leaky-report.json"))
assert r["count"] >= 4, f"expected >=4 findings, got {r['count']}"
print(f"PASS leaky scan found {r['count']} secrets")
PY

python3 scripts/scan.py samples/clean --out output/clean-report.json
python3 - <<'PY'
import json
r = json.load(open("output/clean-report.json"))
assert r["count"] == 0, f"expected 0 findings, got {r['count']}"
print("PASS clean scan found 0 secrets")
PY

# Private-key header detection tested via a generated (non-committed) fixture.
tmpdir="$(mktemp -d)"
python3 - "$tmpdir" <<'PY'
import sys
path = sys.argv[1] + "/key.txt"
h = "-----BEGIN " + "RSA " + "PRIVATE KEY-----"
f = "-----END " + "RSA " + "PRIVATE KEY-----"
with open(path, "w") as fh:
    fh.write(h + "\nMIIBogIBAAJBALRiMLAH...\n" + f + "\n")
PY
python3 scripts/scan.py "$tmpdir" --out "$tmpdir/pk-report.json"
python3 - <<PY
import json
r = json.load(open("$tmpdir/pk-report.json"))
assert r["count"] >= 1, f"expected private-key finding, got {r['count']}"
print("PASS private-key header detected")
PY
rm -rf "$tmpdir"

echo "Secrets scanning lab validation passed."
