# OpenSearch & Graylog SIEM Log Pipeline Lab

> **Authorized Local Use Only:** Run this lab strictly on isolated loopback-bound Docker networks (`127.0.0.1`). All sample events use RFC 5737 documentation IP addresses.

## Purpose and Learning Objectives

Learn centralized log aggregation, GELF/Syslog ingestion, OpenSearch indexing, and Graylog pipeline-based detection engineering as an alternative SIEM stack alongside Wazuh and Elastic Security.

- Operate a 3-tier Graylog 6.1 + OpenSearch 2.18 + MongoDB 7.0 stack with isolated internal database networks.
- Configure GELF UDP/TCP and Syslog UDP inputs on `127.0.0.1`.
- Write Graylog processing pipeline rules (`pipelines/security-detection.rule`) that tag SSH brute-force and SQLi events with MITRE ATT&CK fields and route them to dedicated alert streams.

## Architecture

```mermaid
flowchart LR
  SRC["Lab Hosts / Synthetic GELF & Syslog"] -->|"127.0.0.1:12201 / 15140"| GL["Graylog 6.1 Server (:19002 UI)"]
  GL -->|"graylog_internal (internal: true)"| OS["OpenSearch 2.18 (Index Store)"]
  GL -->|"graylog_internal (internal: true)"| MONGO["MongoDB 7.0 (Config & Streams)"]
```

## Prerequisites and Hardware Sizing

- **Minimum:** 4 CPU cores, 4 GB RAM, 10 GB free disk, Docker Engine with Compose v2.
- **Recommended:** 4 CPU cores, 6 GB RAM.

## Port Map and Credentials

| Service | Host Binding | Container Port | Notes |
| --- | --- | --- | --- |
| Graylog Web UI & API | `127.0.0.1:19002` | `9000/tcp` | Edge bridge (`enable_ip_masquerade: false`) |
| GELF Input | `127.0.0.1:12201` | `12201/tcp` & `12201/udp` | Structured JSON telemetry |
| Syslog Input | `127.0.0.1:15140` | `15140/udp` | RFC 5424 / BSD syslog |
| OpenSearch & MongoDB | Internal only | `9200/tcp`, `27017/tcp` | Unreachable from host (`graylog_internal`) |

| Account | Password Source | Notes |
| --- | --- | --- |
| `admin` | Generated randomly by `scripts/setup.sh` (printed once on setup; SHA-256 hash stored in `.env`) | Mode `600` `.env` is gitignored |

## Quick Start

```sh
cd SOC-Labs/opensearch-graylog-lab
make setup
make up
make test
```

Open `http://127.0.0.1:19002` and sign in with `admin` and the generated password printed by `make setup`.

## Guided Exercises (Beginner to Advanced)

1. **Beginner — Configure GELF UDP Input:** In Graylog (`System -> Inputs`), launch a `GELF UDP` input on port `12201`, then run `make test` to ingest a synthetic SSH brute-force event.
2. **Intermediate — Detection Pipeline Rules:** Create a `Security Alerts` stream and import the two rules from `pipelines/security-detection.rule` to automatically tag `T1110` and `T1190` events.
3. **Advanced — Cross-Lab Syslog Forwarding:** Forward Nginx or Suricata logs from `Penetration-Testing-Labs/web-api-range` or `SOC-Labs/suricata-lab` to `127.0.0.1:15140` and build a Graylog dashboard tracking top source IPs and MITRE techniques.

## MITRE ATT&CK Mapping

| Technique | Pipeline Rule | Trigger Condition |
| --- | --- | --- |
| `T1110` — Brute Force | `tag_ssh_bruteforce_attempt` | `Failed password for` auth failure telemetry |
| `T1190` — Exploit Public-Facing Application | `tag_web_sqli_probe` | SQLi regex (`UNION SELECT`, `OR 1=1`, `SLEEP(`) |

## Detection and Remediation Notes

- Enforce TLS and mutual authentication on GELF/Syslog inputs in production networks; keep OpenSearch and MongoDB on non-routable internal subnets.
- Enable OpenSearch Security plugin with per-service TLS certificates before moving beyond a local loopback lab.

## Troubleshooting

- **OpenSearch fails to start on Linux (`vm.max_map_count`):** Run `sudo sysctl -w vm.max_map_count=262144` on the host.
- **Check container health:** `docker compose ps` and `make logs`.

## Teardown

```sh
make down    # Stop services, keep volumes
make reset   # Stop services and delete all named volumes
```

## References & Further Learning

- [Graylog Documentation](https://go2docs.graylog.org/)
- [OpenSearch Documentation](https://opensearch.org/docs/latest/)
- [Graylog GELF Input](https://go2docs.graylog.org/current/getting_in_log_data/gelf.html)
