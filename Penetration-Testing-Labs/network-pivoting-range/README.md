# Multi-Subnet Network Segmentation & Pivoting Lab

> **Authorized Local Use Only:** All containers run on isolated Docker bridges (`dmz_edge`, `corp_internal`, `vault_internal`). Only the DMZ HTTP gateway binds to `127.0.0.1:28082`.

## Purpose and Learning Objectives

Models a realistic three-tier enterprise network (`DMZ -> Corporate Internal -> Restricted Vault`) so security engineers and penetration testers can validate segmentation boundaries, study multi-hop routing/tunneling visibility, and build lateral-movement detections.

- Verify that `dmz-gateway` cannot route directly to `vault-db` across the isolated `vault_internal` segment.
- Practice network discovery and route inspection from dual-homed hosts (`corp-pivot-host`).
- Pair with `SOC-Labs/zeek-lab` and `SOC-Labs/suricata-lab` to detect anomalous east-west tunneling (`T1572`, `T1090.001`).

## Architecture

```mermaid
flowchart LR
  HOST["Analyst Host (127.0.0.1)"] -->|"127.0.0.1:28082"| DMZ["dmz-gateway (dmz_edge + corp_internal)"]
  DMZ -->|"corp_internal (internal: true)"| CORP["corp-pivot-host (corp_internal + vault_internal)"]
  CORP -->|"vault_internal (internal: true)"| VAULT["vault-db PostgreSQL 16 (vault_internal only)"]
```

## Prerequisites and Hardware Sizing

- **Minimum:** 2 CPU cores, 1 GB RAM, 2 GB disk, Docker Compose v2.

## Port Map and Credentials

| Service | Host Binding | Networks | Notes |
| --- | --- | --- | --- |
| `dmz-gateway` | `127.0.0.1:28082` | `dmz_edge`, `corp_internal` | Entry HTTP perimeter container |
| `corp-pivot-host` | None (internal only) | `corp_internal`, `vault_internal` | Dual-homed internal tier (`read_only`, `cap_drop: ALL`) |
| `vault-db` | None (internal only) | `vault_internal` | PostgreSQL `16.6-alpine` restricted database tier |

| Credential | Source | Notes |
| --- | --- | --- |
| `VAULT_DB_USER` / `VAULT_DB_PASSWORD` | Generated randomly in `.env` by `make setup` | Mode `600`, gitignored |

## Quick Start

```sh
cd Penetration-Testing-Labs/network-pivoting-range
make setup
make up
make test
```

## Guided Exercises (Beginner to Advanced)

1. **Beginner — Verify 3-Tier Segmentation:** Run `make test` to confirm `dmz-gateway` cannot connect directly to `vault-db:5432`, while `corp-pivot-host` can reach `vault-db:5432`.
2. **Intermediate — Interface & Route Enumeration:** Inspect dual-homed network interfaces (`ip addr` / `ip route`) inside `dmz-gateway` and `corp-pivot-host` to map internal subnets without host-level visibility.
3. **Advanced — Detection Engineering for Lateral Tunneling:** Compare normal DMZ HTTP traffic against east-west database connections and author Zeek/Suricata rules alerting on unexpected proxy or tunnel connections across network zones.

## MITRE ATT&CK Mapping

| Technique | Assessment Concept | Defensive Countermeasure |
| --- | --- | --- |
| `T1090.001` — Internal Proxy | Multi-subnet pivoting through dual-homed hosts | Micro-segmentation, egress filtering, strict firewall ACLs |
| `T1572` — Protocol Tunneling | Encapsulating internal traffic over allowed ports | Deep packet inspection (Zeek/Suricata) & host telemetry |

## Detection and Remediation Notes

- Eliminate unnecessary dual-homed hosts bridging DMZ and database subnets; enforce jump-host MFA, short-lived SSH certificates, and strict east-west network policies.

## Troubleshooting

- **Check segmentation test output:** `make test` and `make logs`.

## Teardown

```sh
make down
make reset
```

## References & Further Learning

- [MITRE ATT&CK T1021 Remote Services](https://attack.mitre.org/techniques/T1021/)
- [Nmap Reference Guide](https://nmap.org/book/man.html)
- [PTES: Penetration Testing Execution Standard](http://www.pentest-standard.org/)
