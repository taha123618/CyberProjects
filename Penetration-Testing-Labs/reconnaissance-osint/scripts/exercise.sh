#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

curl --fail --show-error http://127.0.0.1:18080/
if command -v dig >/dev/null 2>&1; then
  answer="$(dig +short @127.0.0.1 -p 15353 app.lab.test A)"
  test "$answer" = "127.0.0.1"
  echo "Resolved app.lab.test to $answer through isolated CoreDNS."
else
  echo "dig unavailable; DNS exercise skipped."
fi
if command -v nmap >/dev/null 2>&1; then
  nmap -p 18080 -sV -Pn 127.0.0.1
else
  echo "Nmap unavailable; HTTP target validation completed."
fi
