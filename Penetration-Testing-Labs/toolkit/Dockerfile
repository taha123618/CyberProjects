# Shared, pinned offensive-security toolkit for the Penetration-Testing-Labs.
# Built once and reused by labs that need real scanners rather than tool names in a README.
# Every third-party binary is pinned to a version and a SHA-256 checksum.
FROM alpine:3.25

SHELL ["/bin/ash", "-eo", "pipefail", "-c"]

ARG TARGETARCH
ARG NUCLEI_VERSION=3.11.1
ARG NUCLEI_SHA256_AMD64=ea63d4ae232808cd7c6bc00d0142428e231fab59dae01042246097d195835ab6
ARG NUCLEI_SHA256_ARM64=8044e3d9768ba0a744b2872c1a87e813006f013da97ca9f50f7661a4203bec07
ARG GOBUSTER_VERSION=3.8.2
ARG GOBUSTER_SHA256_AMD64=c8a8c6a966eeb011d682a0ef2305a3e3a86b8b3fabe744350c00a766cc0f8021
ARG GOBUSTER_SHA256_ARM64=84b175ae5ae770efddb3e675b0e24e56ef0f484a0d751beff0b0629e52c7f4da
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
 && case "${TARGETARCH}" in \
      arm64) NUCLEI_ASSET="linux_arm64"; NUCLEI_SHA="${NUCLEI_SHA256_ARM64}"; GOBUSTER_ASSET="Linux_arm64"; GOBUSTER_SHA="${GOBUSTER_SHA256_ARM64}" ;; \
      *) NUCLEI_ASSET="linux_amd64"; NUCLEI_SHA="${NUCLEI_SHA256_AMD64}"; GOBUSTER_ASSET="Linux_x86_64"; GOBUSTER_SHA="${GOBUSTER_SHA256_AMD64}" ;; \
    esac \
 && wget -q "https://github.com/projectdiscovery/nuclei/releases/download/v${NUCLEI_VERSION}/nuclei_${NUCLEI_VERSION}_${NUCLEI_ASSET}.zip" -O /tmp/nuclei.zip \
 && echo "${NUCLEI_SHA}  /tmp/nuclei.zip" | sha256sum -c - \
 && unzip -q /tmp/nuclei.zip -d /usr/local/bin \
 && chmod 0755 /usr/local/bin/nuclei \
 && wget -q "https://github.com/OJ/gobuster/releases/download/v${GOBUSTER_VERSION}/gobuster_${GOBUSTER_ASSET}.tar.gz" -O /tmp/gobuster.tar.gz \
 && echo "${GOBUSTER_SHA}  /tmp/gobuster.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/gobuster.tar.gz -C /usr/local/bin gobuster \
 && chmod 0755 /usr/local/bin/gobuster \
 && rm -f /tmp/nuclei.zip /tmp/gobuster.tar.gz \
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
