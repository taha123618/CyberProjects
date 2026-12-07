#!/usr/bin/env bash
set -euo pipefail

rm -f /tmp/wazuh-ent-target-ready
mkdir -p /run/sshd /home/labops/.ssh
if [ -f /run/secrets/labops_authorized_keys ]; then
  install -o labops -g labops -m 600 /run/secrets/labops_authorized_keys /home/labops/.ssh/authorized_keys
fi
chmod 700 /home/labops/.ssh
chown -R labops:labops /home/labops/.ssh

sshd -t
rm -f /run/sshd.pid
/usr/sbin/sshd

rm -f /run/rsyslogd.pid /var/run/rsyslogd.pid
/usr/sbin/rsyslogd

nginx -t
rm -f /run/nginx.pid
nginx

# Container kernels without audit namespaces disallow netlink auditd; load cleanly when permitted.
if command -v auditd >/dev/null 2>&1; then
  rm -f /run/auditd.pid
  if auditd >/tmp/auditd-boot.log 2>&1; then
    augenrules --load >/tmp/auditd-rules.log 2>&1 || true
  else
    echo "auditd unavailable in this container kernel; falling back to syslog/rsyslog/FIM telemetry." >&2
  fi
fi

SURICATA_INTERFACE="${SURICATA_INTERFACE:-eth0}"
rm -f /run/suricata.pid /var/run/suricata.pid
suricata_args=(-c /etc/suricata/suricata.yaml -i "$SURICATA_INTERFACE" -k none)
if [ -f /etc/suricata/rules/suricata.rules ] || [ -f /var/lib/suricata/rules/suricata.rules ]; then
  suricata_args+=(-s /etc/suricata/enterprise-suricata.rules)
else
  suricata_args+=(-S /etc/suricata/enterprise-suricata.rules)
fi
if ! suricata -T "${suricata_args[@]}" >/tmp/suricata-check.log 2>&1; then
  cat /tmp/suricata-check.log >&2
  exit 1
fi
suricata "${suricata_args[@]}" -D

if [ -x /var/ossec/bin/wazuh-control ]; then
  /var/ossec/bin/wazuh-control start || true
fi

touch /tmp/wazuh-ent-target-ready
exec tail -f /dev/null
