#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

python3 - <<'PY'
import pathlib, re, sys
for rfile in ("rules/local.rules", "rules/ips-drop-example.rules"):
    lines = [l.strip() for l in pathlib.Path(rfile).read_text(encoding="utf-8").splitlines() if l.strip() and not l.strip().startswith("#")]
    assert lines, f"No rules in {rfile}"
    for l in lines:
        assert re.match(r'^(alert|drop)\s+\w+\s+.*sid:\d+;\s*rev:\d+;\)$', l), f"Malformed rule: {l}"
    print(f"PASS suricata rule syntax {rfile} ({len(lines)} rules)")
PY

for req in .env.example .gitignore README.md docker-compose.yml config/suricata.yaml config/threshold.config config/edge-proxy.conf rules/local.rules rules/ips-drop-example.rules; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Suricata lab validation passed."
