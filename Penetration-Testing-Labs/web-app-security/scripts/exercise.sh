#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
compose="$lab/docker-compose.yml"
evidence="$lab/evidence"
mkdir -p "$evidence"

JUICE="http://juice-shop:3000"
SQLI="http://sqli-target:5000"
toolkit=(docker compose -f "$compose" run --rm toolkit)
# FFuf and Nuclei write config/cache under HOME; use the writable /tmp tmpfs.
writable_toolkit=(docker compose -f "$compose" run --rm -e HOME=/tmp toolkit)

pass() { printf 'PASS %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; exit 1; }

assert_contains() {
  local file="$1" needle="$2" label="$3"
  grep -qF -- "$needle" "$file" || fail "$label (expected '$needle' in $file)"
  pass "$label"
}

# --- Target readiness (inside the internal lab network) --------------------
"${toolkit[@]}" curl --fail --silent --show-error --retry 30 --retry-delay 2 \
  "$JUICE/" > "$evidence/juice-shop-home.html"
assert_contains "$evidence/juice-shop-home.html" "OWASP Juice Shop" \
  'Juice Shop home page reachable'

"${toolkit[@]}" curl --fail --silent --show-error --retry 20 --retry-delay 2 \
  "$SQLI/health" > "$evidence/sqli-health.json"
assert_contains "$evidence/sqli-health.json" '"status":"ok"' \
  'synthetic SQLi target reachable'

# --- FFuf directory discovery ----------------------------------------------
"${writable_toolkit[@]}" ffuf -u "$JUICE/FUZZ" \
  -w /lab/wordlists/common.txt \
  -mc 200,301,302,401,403 -t 8 -noninteractive -scrapers none \
  -o /lab/evidence/ffuf-directories.json -of json 2>&1 |
  tee "$evidence/ffuf-directories.txt"
test -s "$evidence/ffuf-directories.json" || fail 'FFuf wrote no JSON result file'
assert_contains "$evidence/ffuf-directories.json" "\"url\":\"$JUICE/login\"" \
  'FFuf discovered /login on Juice Shop'
assert_contains "$evidence/ffuf-directories.json" "\"url\":\"$JUICE/api-docs\"" \
  'FFuf discovered /api-docs on Juice Shop'
pass 'FFuf directory discovery completed (JSON saved to evidence)'

# --- Nuclei custom OWASP-style template ------------------------------------
set +e
"${writable_toolkit[@]}" nuclei -u "$JUICE" \
  -t /lab/templates/lab-owasp-checks.yaml \
  -o /lab/evidence/nuclei-owasp.txt 2>&1 |
  tee "$evidence/nuclei-owasp-run.txt"
nuclei_rc=${PIPESTATUS[0]}
set -e
assert_contains "$evidence/nuclei-owasp-run.txt" 'lab-owasp-checks' \
  'Nuclei loaded the local OWASP template'
findings="$(grep -c '\[lab-owasp-checks\]' "$evidence/nuclei-owasp.txt" 2>/dev/null || true)"
test "${findings:-0}" -ge 2 || fail "Nuclei reported $findings findings, expected at least 2"
pass "Nuclei custom template reported $findings findings (exit $nuclei_rc)"

# --- OWASP ZAP baseline (pinned official image, internal network only) ------
set +e
docker compose -f "$compose" run --rm zap \
  zap-baseline.py -t "$JUICE" 2>&1 | tee "$evidence/zap-baseline.txt"
zap_rc=${PIPESTATUS[0]}
set -e
assert_contains "$evidence/zap-baseline.txt" 'ZAP Baseline Scan' \
  'OWASP ZAP baseline scan started'
assert_contains "$evidence/zap-baseline.txt" 'FAIL-NEW' \
  'OWASP ZAP baseline summary present'
pass "ZAP baseline completed (exit $zap_rc; findings are expected in a vulnerable lab)"

# --- SQLMap against the dedicated synthetic target ONLY ---------------------
set +e
"${toolkit[@]}" sqlmap \
  -u "$SQLI/item?id=1" \
  --batch --level=1 --risk=1 --dump --disable-coloring \
  --output-dir=/lab/evidence/sqlmap 2>&1 | tee "$evidence/sqlmap-item.txt"
sqlmap_rc=${PIPESTATUS[0]}
set -e
assert_contains "$evidence/sqlmap-item.txt" "Parameter: id (GET)" \
  'SQLMap identified the GET parameter id'
assert_contains "$evidence/sqlmap-item.txt" 'boolean-based blind' \
  'SQLMap confirmed boolean-based blind injection'
assert_contains "$evidence/sqlmap-item.txt" 'Lab Widget' \
  'SQLMap dumped the synthetic items table'
pass "SQLMap confirmed and exploited SQLi on the synthetic target (exit $sqlmap_rc)"

printf '\nPASS web-app-security exercise: all checks succeeded.\n'
printf 'Evidence: %s\n' "$evidence"
