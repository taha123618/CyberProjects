#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

for f in scripts/*.sh; do
  bash -n "$f" && echo "PASS bash -n $f"
done

python3 - <<'PY'
import json, pathlib, sys
rules = json.loads(pathlib.Path("rules/detection-rules.json").read_text(encoding="utf-8"))
assert isinstance(rules, list) and len(rules) >= 3
for r in rules:
    for k in ("rule_id", "name", "query", "severity", "index"):
        assert k in r and r[k], f"Missing {k} in rule"
print(f"PASS json rules/detection-rules.json ({len(rules)} rules)")
PY

docker compose --env-file .env.example config --quiet && echo "PASS docker compose config"

python3 - <<'PY'
import pathlib, re, sys
txt = pathlib.Path("docker-compose.yml").read_text(encoding="utf-8")
for m in re.finditer(r'-\s*"([^"]+)"', txt):
    val = m.group(1)
    if ":" in val and not val.startswith(("http", "/")) and re.search(r':\d+$', val):
        if not val.startswith("127.0.0.1:"):
            print(f"FAIL non-loopback port mapping: {val}", file=sys.stderr)
            sys.exit(1)
print("PASS loopback-only port bindings")
PY

for req in .env.example .gitignore README.md docker-compose.yml config/filebeat.yml rules/detection-rules.json; do
  test -f "$req" && echo "PASS test -f $req"
done

echo "Elastic Security lab validation passed."
