FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl gnupg iproute2 iputils-ping iptables lsb-release net-tools nginx \
        openssh-server python3 rsyslog sudo suricata tcpdump wget \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd \
    && sed -i '/imklog/s/^/#/' /etc/rsyslog.conf

COPY rules/advanced-suricata.rules /etc/suricata/advanced-suricata.rules
COPY scripts/bootstrap.sh /usr/local/bin/wazuh-adv-bootstrap
COPY sshd_config.d/wazuh-lab.conf /etc/ssh/sshd_config.d/99-wazuh-lab.conf
RUN chmod 755 /usr/local/bin/wazuh-adv-bootstrap

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD test -f /tmp/wazuh-adv-target-ready

CMD ["/usr/local/bin/wazuh-adv-bootstrap"]
