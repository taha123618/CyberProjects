# Enterprise SOC Architecture & Hardening Controls

## Network Micro-Segmentation

```mermaid
flowchart LR
  M["wazuh.manager"] -->|"mTLS TLSv1.2+ + Secret File Token<br/>(enterprise-siem-internal, no egress)"| S["wazuh-ent-soar (UID 10001)"]
  T["wazuh-ent-target (key-only SSH, Nginx, Suricata, auditd)"] -->|"Agent TLS 1514/1515 (authd password)"| M
  R["wazuh-ent-redteam (UID 10002)"] -->|"Web RCE & SSH key probes"| T
  W["Windows / macOS / External Linux Endpoints"] -->|"Agent TLS + authd password"| M
```

## Production Controls Implemented

1. **Authenticated Agent Enrollment (`authd`)**:
   - `wazuh-docker` uses [manager-enterprise.xml.tpl](../wazuh/config/manager-enterprise.xml.tpl) (`<use_password>yes</use_password>`) paired with `/var/ossec/etc/authd.pass` generated in [setup.sh](../scripts/setup.sh).
2. **Mutual-TLS Control Plane & Zero Inline Secrets**:
   - [setup.sh](../scripts/setup.sh) issues a dedicated 4096-bit internal CA and separate server (`wazuh-ent-soar`) and client (`wazuh.manager`) certificates.
   - [custom-mtls-webhook.py](../wazuh/integrations/custom-mtls-webhook.py) reads the Bearer token from `/var/ossec/etc/secrets/soar_token` (`mode 640`, `root:wazuh`) rather than placing secrets inside `wazuh_manager.conf`.
   - [server.py](../soar-webhook/server.py) enforces `ssl.CERT_REQUIRED`, security response headers (`Strict-Transport-Security`, `X-Content-Type-Options`, `Cache-Control`), `application/json` content-type validation, per-IP sliding-window rate limiting (`429`), and 3-generation log rotation.
3. **Container & Host Hardening**:
   - Non-root execution, `cap_drop: ALL`, `no-new-privileges:true`, read-only root filesystems, and `pids_limit`/`mem_limit`/`cpus` quotas on SOAR and adversary containers.
   - Pinned `ubuntu:22.04@sha256:...` digests across all custom Dockerfiles enforced by [validate.sh](../scripts/validate.sh).
4. **Known Single-Host Homelab Constraints**:
   - Docker Desktop on macOS runs inside a Linux VM whose kernel namespaces may restrict `auditd` netlink inside containers; `target/scripts/bootstrap.sh` logs this cleanly and external Linux hosts get full kernel `auditd` via [configure-linux-enterprise.sh](../endpoints/linux/configure-linux-enterprise.sh).
   - Single-node `wazuh-docker` runs SIEM components on one host rather than a multi-node HA cluster.
