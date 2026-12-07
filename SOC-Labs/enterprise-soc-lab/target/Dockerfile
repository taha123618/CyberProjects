FROM ubuntu:22.04@sha256:b000e69a50ff940390233025e7a337fb8469b509e2334fa4d018ac30f3e18cdb

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        auditd audispd-plugins ca-certificates curl gnupg iproute2 iputils-ping \
        iptables lsb-release net-tools nginx openssh-server python3 rsyslog sudo suricata \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd /var/log/audit \
    && sed -i '/imklog/s/^/#/' /etc/rsyslog.conf \
    && useradd --create-home --shell /bin/bash labops \
    && usermod -L labops \
    && mkdir -p /home/labops/.ssh \
    && chmod 700 /home/labops/.ssh \
    && chown -R labops:labops /home/labops/.ssh \
    && rm -f /etc/nginx/sites-enabled/default

COPY nginx/enterprise-site.conf /etc/nginx/sites-enabled/enterprise-site.conf
COPY sshd_config.d/enterprise-sshd.conf /etc/ssh/sshd_config.d/99-enterprise-soc.conf
COPY rules/enterprise-suricata.rules /etc/suricata/enterprise-suricata.rules
COPY auditd/99-enterprise-soc.rules /etc/audit/rules.d/99-enterprise-soc.rules
COPY scripts/bootstrap.sh /usr/local/bin/wazuh-ent-bootstrap
RUN chmod 755 /usr/local/bin/wazuh-ent-bootstrap

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD test -f /tmp/wazuh-ent-target-ready

CMD ["/usr/local/bin/wazuh-ent-bootstrap"]
