# Shared, pinned offensive-security toolkit for the Penetration-Testing-Labs.
# Built once and reused by labs that need real scanners rather than tool names in a README.
# Every third-party binary is pinned to a version and a SHA-256 checksum.
FROM alpine:3.21

ARG NUCLEI_VERSION=3.11.1
ARG NUCLEI_SHA256=ea63d4ae232808cd7c6bc00d0142428e231fab59dae01042246097d195835ab6
ARG GOBUSTER_VERSION=3.8.2
ARG GOBUSTER_SHA256=c8a8c6a966eeb011d682a0ef2305a3e3a86b8b3fabe744350c00a766cc0f8021
ARG SQLMAP_VERSION=1.10.12

RUN apk add --no-cache \
      bash \
      bind-tools \
      ca-certificates \
      curl \
      ffuf \
      jq \
      nikto \
      nmap \
      openssl \
      py3-pip \
      python3 \
      tar \
      unzip \
      wget \
 && python3 -m pip install --no-cache-dir --break-system-packages "sqlmap==${SQLMAP_VERSION}" \
 && cd /tmp \
 && wget -q "https://github.com/projectdiscovery/nuclei/releases/download/v${NUCLEI_VERSION}/nuclei_${NUCLEI_VERSION}_linux_amd64.zip" -O nuclei.zip \
 && echo "${NUCLEI_SHA256}  nuclei.zip" | sha256sum -c - \
 && unzip -q nuclei.zip -d /usr/local/bin \
 && chmod 0755 /usr/local/bin/nuclei \
 && wget -q "https://github.com/OJ/gobuster/releases/download/v${GOBUSTER_VERSION}/gobuster_Linux_x86_64.tar.gz" -O gobuster.tar.gz \
 && echo "${GOBUSTER_SHA256}  gobuster.tar.gz" | sha256sum -c - \
 && tar -xzf gobuster.tar.gz -C /usr/local/bin gobuster \
 && chmod 0755 /usr/local/bin/gobuster \
 && rm -f nuclei.zip gobuster.tar.gz \
 && ln -s /usr/bin/nikto.pl /usr/local/bin/nikto \
 && addgroup -S lab && adduser -S -G lab -h /home/lab lab \
 && mkdir -p /lab/evidence && chown -R lab:lab /home/lab /lab

USER lab
WORKDIR /lab
# Lab services run with a read-only root filesystem and a writable tmpfs at
# /tmp. Scanners such as FFuf and Nuclei write config/cache under $HOME, so it
# must point at the writable tmpfs.
ENV HOME=/tmp
CMD ["sleep", "infinity"]
