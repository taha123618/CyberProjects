#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker exec pentest-password-tools john --list=formats >/dev/null
docker exec pentest-password-tools john --format=Raw-MD5 --wordlist=/lab/wordlist.txt /lab/lab-hashes.txt
docker exec pentest-password-tools hashcat --quiet --potfile-path=/tmp/lab-hashcat.potfile \
  -m 0 -a 0 /lab/lab-hashes.txt /lab/wordlist.txt
docker exec pentest-password-tools hashcat --quiet --potfile-path=/tmp/lab-hashcat.potfile \
  --show -m 0 /lab/lab-hashes.txt
