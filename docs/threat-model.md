# Platform Threat Model & Security Architecture

This document defines the trust boundaries, assets, threats, and enforced engineering controls protecting the analyst host while running intentionally vulnerable targets and defensive SOC stacks in `CyberProjects`.

## Trust Boundaries

```mermaid
flowchart LR
  subgraph Host["Analyst Host (Trusted)"]
    CLI["scripts/lab.sh · manage-lab.sh · Makefile"]
    ENV[".env (mode 600, gitignored)"]
    UI["Browser / Local Tools (127.0.0.1 only)"]
  end

  subgraph Edge["Edge Bridge (enable_ip_masquerade: false)"]
    PUB["Published Target / UI Container"]
  end

  subgraph Internal["Assessment / SIEM Plane (internal: true)"]
    INT["Internal Targets, Scanners, SOAR, Databases"]
  end

  UI -->|"Loopback Only (127.0.0.1)"| PUB
  PUB <-->|"No Outbound NAT"| INT
```

## Protected Assets

1. **Analyst Workstation & LAN**: Must remain isolated from intentionally vulnerable containers (`Juice Shop`, `DVWA`, synthetic `SQLi`/API targets, Cowrie honeypot) and untrusted downloaded forensic artifacts (`cridex.vmem`).
2. **Lab Credentials & Secrets**: Generated SIEM/MISP/TheHive/Velociraptor passwords and mTLS keys must never leak into Git, XML configs, or process command lines (`ps`).
3. **External / Third-Party Networks**: Offensive tooling and simulation scripts must never accidentally target public infrastructure.

## Threat Matrix & Enforced Mitigations

| Threat | Boundary Violated | Enforced Control | Automated Enforcement |
|---|---|---|---|
| Vulnerable lab exposed to LAN/Internet | Host network -> Container | Strict `127.0.0.1` port binds (`!override` on upstream stacks); `enable_ip_masquerade: false` on edge bridges; `internal: true` on assessment/SOAR planes | `Penetration-Testing-Labs/scripts/check-compose-safety.py` + `manage-lab.sh` pre-start gate + per-lab `validate.sh` |
| Compromised target pivots to SOAR or host | Container -> Internal plane / Host | `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, non-root UIDs, zero `/var/run/docker.sock` mounts, dedicated `--internal` SOAR bridges (`adv-soar-internal`, `enterprise-siem-internal`) | `enterprise-soc-lab/scripts/validate.sh` `check_compose_security_posture` + Compose safety checks |
| Credential leakage in Git, XML, or `ps` | Secret store -> Repo / CLI | `.env` gitignored & `chmod 600`; secret files (`/var/ossec/etc/secrets/*`, `mode 640`); stdin `curl -K -` / `-d @-`; `gitleaks` CI scanning | `gitleaks-action` + `validate-pentest-labs.sh` secret scan + `check_secret_hygiene` |
| Supply-chain drift or tampered downloads | Upstream registry/URL -> Host | Zero `:latest` tags; SHA-256 checksum verification before promotion (`toolkit/Dockerfile`, `memory-forensics-lab/scripts/fetch-sample.sh`, Windows Authenticode + optional SHA-256 pinning) | `scripts/check-ports-and-pinning.py` + `make validate` |
| Shell injection / path traversal in helper scripts | CLI arg -> Host filesystem/container | Regex allowlists (`^[a-z0-9-]+$`, `^[A-Za-z0-9._-]+$`), rejection of `..`/absolute paths, tar member validation in `restore-volumes.sh`, positional `-- "$ARG"` passing | Regression tests + `bash -n` + CI `shellcheck` |
| Accidental attack against non-lab targets | Lab script -> Production network | Explicit authorization env guards (`*_AUTHORIZED=I_OWN_THIS_LAB`), RFC 5737 documentation IPs (`198.51.100.0/24`), fixed loopback checks (`audit-local.sh`) | Hard fail-closed checks at script start |

## Residual Risks & Operator Responsibilities

- **Host-network NSM (`soc-stack-lab/suricata`)**: Uses `network_mode: host` on Linux to capture LAN/bridge traffic; run only on dedicated isolated lab hosts.
- **VM-based ranges (`Security Onion`, `OSSIM`, `Active Directory`, `Wireless`)**: Isolation depends on configuring Host-Only / Internal hypervisor adapters with no bridge to corporate or home production networks.
- **Container kernel sharing**: Docker containers share the host Linux kernel (or Docker Desktop Linux VM kernel on macOS). Never detonate live, unverified malware inside Docker containers.
