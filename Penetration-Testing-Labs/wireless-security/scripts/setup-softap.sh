#!/usr/bin/env bash
set -euo pipefail

: "${LAB_WIFI_AUTHORIZED:?Set LAB_WIFI_AUTHORIZED=I_OWN_THIS_LAB}"
test "$LAB_WIFI_AUTHORIZED" = "I_OWN_THIS_LAB" || exit 1

command -v hostapd >/dev/null || { echo "hostapd is not installed" >&2; exit 1; }
command -v dnsmasq >/dev/null || { echo "dnsmasq is not installed" >&2; exit 1; }

cat <<'EOF'
Review hostapd/dnsmasq defaults for an isolated physical or virtual wireless adapter.
Do not run this script on a production or shared Wi-Fi interface.
EOF
