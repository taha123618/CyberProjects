#!/usr/bin/env bash
set -euo pipefail

mkdir -p /run/sshd
rm -f /run/sshd.pid
/usr/sbin/sshd

rm -f /run/rsyslogd.pid /var/run/rsyslogd.pid
/usr/sbin/rsyslogd

rm -f /run/nginx.pid
nginx

if [ -x /var/ossec/bin/wazuh-control ]; then
  /var/ossec/bin/wazuh-control start || true
fi

touch /tmp/wazuh-interm-web-ready
exec tail -f /dev/null
