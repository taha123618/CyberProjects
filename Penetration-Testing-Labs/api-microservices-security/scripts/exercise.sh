#!/usr/bin/env bash
set -euo pipefail

BASE="http://127.0.0.1:18090"
curl --fail --show-error "$BASE/health"

ALICE="$(curl --fail --silent --show-error -H 'Content-Type: application/json' \
  -d '{"username":"alice","password":"alice-lab-password"}' "$BASE/login" | python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])')"

curl --fail --show-error -H "Authorization: Bearer $ALICE" "$BASE/api/users/202"
curl --fail --show-error -H "Authorization: Bearer $ALICE" "$BASE/api/tenants/beta/orders"
curl --fail --show-error -H "Authorization: Bearer $ALICE" \
  -H 'Content-Type: application/json' -d '{"query":"profile"}' "$BASE/graphql"
for _ in 1 2 3 4 5; do
  status="$(curl --silent --output /dev/null --write-out '%{http_code}' \
    -H 'Content-Type: application/json' \
    -d '{"username":"alice","password":"wrong-lab-password"}' "$BASE/login")"
  test "$status" = "401"
done
echo "Observed no rate limit after five synthetic invalid attempts (expected training weakness)."
