#!/usr/bin/env bash
set -euo pipefail

lab="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

curl --fail --show-error --retry 20 --retry-delay 2 http://127.0.0.1:3000/
