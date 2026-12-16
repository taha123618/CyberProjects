#!/usr/bin/env bash
set -euo pipefail

curl --fail --show-error http://127.0.0.1:18443/
if command -v nmap >/dev/null 2>&1; then
  nmap -p 18443 -sV -sC -Pn 127.0.0.1
else
  echo "Nmap unavailable; HTTP target validation completed."
fi
