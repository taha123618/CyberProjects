#!/usr/bin/env bash
set -euo pipefail

mkdir -p /run/sshd
rm -f /run/sshd.pid
/usr/sbin/sshd

if ! command -v rsyslogd >/dev/null 2>&1 || ! command -v python3 >/dev/null 2>&1; then
  apt-get update
  apt-get install -y --no-install-recommends rsyslog python3
  rm -rf /var/lib/apt/lists/*
fi
rm -f /run/rsyslogd.pid /var/run/rsyslogd.pid
/usr/sbin/rsyslogd

SURICATA_INTERFACE="${SURICATA_INTERFACE:-eth0}"
rm -f /run/suricata.pid /var/run/suricata.pid
suricata_args=(-c /etc/suricata/suricata.yaml -i "$SURICATA_INTERFACE" -k none)
if [ -f /etc/suricata/rules/suricata.rules ] || [ -f /var/lib/suricata/rules/suricata.rules ]; then
  if [ -f /etc/suricata/wazuh-lab.rules ]; then
    suricata_args+=(-s /etc/suricata/wazuh-lab.rules)
  fi
elif [ -f /etc/suricata/wazuh-lab.rules ]; then
  suricata_args+=(-S /etc/suricata/wazuh-lab.rules)
fi
if ! suricata -T "${suricata_args[@]}" >/tmp/suricata-check.log 2>&1; then
  cat /tmp/suricata-check.log >&2
  exit 1
fi
suricata "${suricata_args[@]}" -D

if [ -x /var/ossec/bin/wazuh-control ]; then
  /var/ossec/bin/wazuh-control start || true
fi

touch /tmp/wazuh-lab-target-ready
exec tail -f /dev/null
