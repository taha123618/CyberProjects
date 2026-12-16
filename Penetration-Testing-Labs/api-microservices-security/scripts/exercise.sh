#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
compose="$lab/docker-compose.yml"
evidence="$lab/evidence"
mkdir -p "$evidence"

TARGET="http://api-target:8080"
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

# --- Fixture smoke check (inside the internal lab network) -----------------
"${toolkit[@]}" curl --fail --silent --show-error --retry 20 --retry-delay 2 \
  "$TARGET/health" > "$evidence/health.json"
assert_contains "$evidence/health.json" '"status":"ok"' 'health endpoint'

# --- Real token / authorization checks -------------------------------------
login_json="$("${toolkit[@]}" curl --fail --silent --show-error \
  -H 'Content-Type: application/json' \
  -d '{"username":"alice","password":"alice-lab-password"}' "$TARGET/login")"
printf '%s\n' "$login_json" > "$evidence/login.json"
ALICE="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<<"$login_json")"
test -n "$ALICE" || fail 'synthetic JWT issued by /login'
pass 'synthetic JWT issued by /login'

"${toolkit[@]}" curl --fail --silent --show-error -H "Authorization: Bearer $ALICE" \
  "$TARGET/api/users/202" > "$evidence/idor-user.json"
assert_contains "$evidence/idor-user.json" '"tenant":"beta"' \
  'cross-tenant user object exposed (IDOR)'

"${toolkit[@]}" curl --fail --silent --show-error -H "Authorization: Bearer $ALICE" \
  "$TARGET/api/tenants/beta/orders" > "$evidence/idor-orders.json"
assert_contains "$evidence/idor-orders.json" 'LAB-001' \
  'cross-tenant order record exposed (BOLA)'

"${toolkit[@]}" curl --fail --silent --show-error -H "Authorization: Bearer $ALICE" \
  -H 'Content-Type: application/json' -d '{"query":"profile"}' \
  "$TARGET/graphql" > "$evidence/graphql.json"
assert_contains "$evidence/graphql.json" '"profile"' 'GraphQL profile query'

: > "$evidence/rate-limit.txt"
for attempt in 1 2 3 4 5; do
  status="$("${toolkit[@]}" curl --silent --output /dev/null --write-out '%{http_code}' \
    -H 'Content-Type: application/json' \
    -d '{"username":"alice","password":"wrong-lab-password"}' "$TARGET/login")"
  test "$status" = "401" || fail "invalid login attempt $attempt returned $status (expected 401)"
  printf 'attempt %s -> HTTP %s\n' "$attempt" "$status" >> "$evidence/rate-limit.txt"
done
pass 'no rate limit after five synthetic invalid attempts (expected training weakness)'

# --- Real FFuf endpoint discovery ------------------------------------------
"${writable_toolkit[@]}" ffuf -u "$TARGET/FUZZ" \
  -w /lab/wordlists/api-endpoints.txt \
  -mc 200,401,403,405 -t 5 -noninteractive -scrapers none \
  -o /lab/evidence/ffuf-endpoints.json -of json 2>&1 |
  tee "$evidence/ffuf-endpoints.txt"
test -s "$evidence/ffuf-endpoints.json" || fail 'FFuf wrote no JSON result file'
assert_contains "$evidence/ffuf-endpoints.json" "\"url\":\"$TARGET/health\"" \
  'FFuf discovered /health'
assert_contains "$evidence/ffuf-endpoints.json" "\"url\":\"$TARGET/login\"" \
  'FFuf discovered /login'
assert_contains "$evidence/ffuf-endpoints.json" "\"url\":\"$TARGET/graphql\"" \
  'FFuf discovered /graphql'
pass 'FFuf endpoint discovery completed (JSON saved to evidence)'

# --- Real Nuclei custom-template checks ------------------------------------
set +e
"${writable_toolkit[@]}" nuclei -u "$TARGET" \
  -t /lab/templates/lab-api-checks.yaml \
  -o /lab/evidence/nuclei-api.txt 2>&1 |
  tee "$evidence/nuclei-api-run.txt"
nuclei_rc=${PIPESTATUS[0]}
set -e
assert_contains "$evidence/nuclei-api-run.txt" 'lab-api-checks' \
  'Nuclei loaded the local custom template'
findings="$(grep -c '\[lab-api-checks\]' "$evidence/nuclei-api.txt" 2>/dev/null || true)"
test "${findings:-0}" -ge 2 || fail "Nuclei reported $findings findings, expected at least 2"
pass "Nuclei custom template reported $findings findings (exit $nuclei_rc)"

printf '\nPASS api-microservices-security exercise: all checks succeeded.\n'
printf 'Evidence: %s\n' "$evidence"
