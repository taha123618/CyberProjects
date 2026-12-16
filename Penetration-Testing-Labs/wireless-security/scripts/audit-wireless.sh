#!/usr/bin/env bash
set -euo pipefail

: "${LAB_WIFI_AUTHORIZED:?Set LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB}"
test "$LAB_WIFI_AUTHORIZED" = "I_OWN_THIS_LAB" || exit 1

command -v iw >/dev/null || { echo "iw is not installed" >&2; exit 1; }
iw dev
