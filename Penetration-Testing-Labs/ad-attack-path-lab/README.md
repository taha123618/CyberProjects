# Active Directory Attack Path & ADCS Auditing Lab

> **Authorized Local Use Only:** Runs a synthetic OpenLDAP directory on `127.0.0.1:28389` plus a zero-VM Kerberos/ADCS configuration auditor. Full Windows Server AD/ADCS VM deployments must use isolated Host-Only virtual networks (`192.168.57.0/24`) with legal Microsoft Evaluation ISOs.

## Purpose and Learning Objectives

Teaches identity-plane risk assessment and defensive remediation for Active Directory environments — covering Kerberoasting (`T1558.003`), AS-REP Roasting (`T1558.004`), ADCS Certificate Template misconfigurations (`ESC1` / `T1649`), and lateral movement — paired directly with `SOC-Labs/ad-telemetry-lab`.

- Audit synthetic directory objects and LDAP queries on `127.0.0.1:28389`.
- Identify weak Kerberos encryption (`RC4`), disabled pre-authentication, and overly permissive ADCS certificate templates via `scripts/audit_adcs_and_kerberos.py`.
- Validate corresponding Windows Event IDs (`4768`, `4769`, `4886`, `4887`, Sysmon `3` & `10`) in `SOC-Labs/ad-telemetry-lab`.

## Architecture

```mermaid
flowchart LR
  AUD["Analyst CLI / LDAP Audit & Python Auditor"] -->|"127.0.0.1:28389"| LDAP["OpenLDAP Synthetic Directory (dc=corp,dc=lab)"]
  AUD -->|"Purple-Team Telemetry"| SOC["SOC-Labs/ad-telemetry-lab (Fluent Bit :15985 -> OpenSearch)"]
  VM["Optional Host-Only Windows AD/ADCS VM (192.168.57.0/24)"] -.->|"Sysmon + WEF"| SOC
```

## Prerequisites and Hardware Sizing

- **Minimum (Docker LDAP + Offline Kerberos/ADCS Auditor):** 2 CPU cores, 1 GB RAM, 2 GB disk.
- **Recommended (Full Windows Server Evaluation VM Pair via `Penetration-Testing-Labs/active-directory/Vagrantfile`):** 6+ CPU cores, 16 GB RAM, 60 GB disk.

## Port Map and Credentials

| Service | Host Binding | Container Port | Notes |
| --- | --- | --- | --- |
| Synthetic LDAP Directory | `127.0.0.1:28389` | `389/tcp` | Loopback edge bridge (`dc=corp,dc=lab`) |

| Account | Secret Source | Notes |
| --- | --- | --- |
| `cn=admin,dc=corp,dc=lab` | Generated randomly in `.env` by `make setup` | Mode `600`, gitignored |

## Quick Start

```sh
cd Penetration-Testing-Labs/ad-attack-path-lab
make setup
make up
make test
```

## Guided Exercises (Beginner to Advanced)

1. **Beginner — LDAP Enumeration:** Query `ldap://127.0.0.1:28389` (`dc=corp,dc=lab`) to understand directory naming contexts, OUs, and access controls.
2. **Intermediate — Kerberos & ADCS Misconfiguration Audit:** Run `python3 scripts/audit_adcs_and_kerberos.py` and review why `svc_sql` (`T1558.003`), `svc_legacy` (`T1558.004`), and `LabUserESC1` (`T1649`) are flagged while `gmsa_web$` and `HardenedClientAuth` pass.
3. **Advanced — Closed-Loop Detection Validation:** Start `SOC-Labs/ad-telemetry-lab` and replay Event IDs `4768`, `4769`, `4886`, and Sysmon `10` to verify detection dashboards alert on every attack path.

## MITRE ATT&CK Mapping

| Technique | Finding ID | Remediation |
| --- | --- | --- |
| `T1558.003` — Kerberoasting | `AD-KERBEROAST-01` | Use gMSAs and enforce AES-256 Kerberos |
| `T1558.004` — AS-REP Roasting | `AD-ASREP-01` | Require Kerberos pre-authentication on all accounts |
| `T1649` — ADCS Certificate Abuse | `ADCS-ESC1-01` | Remove `ENROLLEE_SUPPLIES_SUBJECT` and require manager approval |

## Detection and Remediation Notes

- Enable Advanced Audit Policies for Kerberos Service Ticket Operations (`4769`) and Certification Services (`4886`/`4887`), and deploy `SOC-Labs/ad-telemetry-lab/config/sysmon-ad-config.xml` and `wef-ad-subscription.xml`.

## Troubleshooting

- **Container startup:** Run `make logs` and ensure port `28389` is free (`make check-ports` at repo root).

## Teardown

```sh
make down
make reset
```

## References & Further Learning

- [BloodHound Community Edition](https://github.com/SpecterOps/BloodHound)
- [Impacket](https://github.com/fortra/impacket)
- [NetExec](https://github.com/Pennyw0rth/NetExec)
- [Certified Pre-Owned (ADCS ESC1)](https://posts.specterops.io/certified-pre-owned-d95910965cd2)
