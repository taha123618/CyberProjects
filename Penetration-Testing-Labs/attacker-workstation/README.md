# Isolated Analyst Workstation & Purple-Team Telemetry Sandbox

> **Authorized Local Use Only:** Contains zero malware or real-world exploits. The analyst workstation runs on an `internal: true` network with `read_only: true` and `cap_drop: ALL`; the telemetry sandbox emits strictly benign HTTP/JSON ATT&CK detection profiles on `127.0.0.1:28443`.

## Purpose and Learning Objectives

Provides a reproducible, non-root ethical-hacking CLI workstation (`nmap`, `curl`, `jq`, `openssl`, `bind-tools`, `tcpdump`, `python3`) paired with an isolated benign Purple-Team telemetry sandbox so defenders and testers can validate beacon/C2 detection logic in Zeek, Suricata, Wazuh, and Elastic Security safely.

- Run controlled enumeration and telemetry verification from a clean, pinned Alpine 3.24 container.
- Inspect benign periodic HTTP/DNS beacon detection profiles (`T1071.001`, `T1071.004`) via `http://127.0.0.1:28443/profiles`.
- Validate beacon interval/jitter detection analytics in `SOC-Labs/zeek-lab` and `SOC-Labs/elastic-security-lab`.

## Architecture

```mermaid
flowchart LR
  OP["Operator CLI (docker compose exec)"] --> WS["analyst-workstation (read_only, cap_drop: ALL)"]
  WS -->|"sandbox_internal (internal: true)"| SB["telemetry-sandbox (:8443)"]
  HOST["Browser / Purple-Team Script (127.0.0.1:28443)"] -->|"sandbox_edge"| SB
```

## Prerequisites and Hardware Sizing

- **Minimum:** 2 CPU cores, 1 GB RAM, 2 GB disk, Docker Compose v2.

## Port Map and Credentials

| Service | Host Binding | Container Port | Notes |
| --- | --- | --- | --- |
| `telemetry-sandbox` | `127.0.0.1:28443` | `8443/tcp` | Benign JSON ATT&CK beacon profile endpoint (`/healthz`, `/profiles`) |
| `analyst-workstation` | None (internal only) | N/A | Accessed via `docker compose exec analyst-workstation bash` |

| Account | Notes |
| --- | --- |
| `analyst` | Unprivileged container user (`HOME=/tmp`, `/lab/evidence` named volume) |

## Quick Start

```sh
cd Penetration-Testing-Labs/attacker-workstation
make setup
make up
make test
```

## Guided Exercises (Beginner to Advanced)

1. **Beginner — Verify Workstation Tooling & Sandbox:** Run `make test` and inspect `http://127.0.0.1:28443/profiles`.
2. **Intermediate — Benign Beacon Traffic Capture:** From `analyst-workstation`, poll `http://telemetry-sandbox:8443/healthz` at a fixed interval and analyze inter-arrival timing jitter.
3. **Advanced — SOC Detection Validation:** Compare fixed-interval check-in timing against Zeek `http.log` / Elastic ES|QL queries in `SOC-Labs/elastic-security-lab/queries/esql-hunts.esql`.

## MITRE ATT&CK Mapping

| Technique | Telemetry Profile | SOC Validation Target |
| --- | --- | --- |
| `T1071.001` — Web Protocols | `periodic-http-checkin` | `SOC-Labs/zeek-lab`, `SOC-Labs/suricata-lab` |
| `T1071.004` — DNS | `dns-txt-telemetry` | `SOC-Labs/zeek-lab`, `SOC-Labs/elastic-security-lab` |

## Detection and Remediation Notes

- Use egress allowlists, DNS query logging, TLS JA3/JA4 fingerprinting, and beacon periodicity scoring to detect unauthorized command-and-control channels.

## Troubleshooting

- **Build errors:** Ensure Docker daemon can pull `alpine:3.24` and `python:3.12-alpine`, then run `make logs`.

## Teardown

```sh
make down
make reset
```

## References & Further Learning

- [MITRE ATT&CK](https://attack.mitre.org/)
- [MITRE Caldera](https://github.com/mitre/caldera)
- [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team)
- [Alpine Linux](https://alpinelinux.org/)
