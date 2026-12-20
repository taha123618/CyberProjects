# SOC Labs

Modular, Docker-based Security Operations Center (SOC) and Digital Forensics & Incident Response (DFIR) home labs. Progress from the three-tier Wazuh labs under [Wazuh-labs/](Wazuh-labs/README.md) up to the full six-tool enterprise SOC stack.

> All labs bind management UIs to `127.0.0.1` by default and share upstream `wazuh-docker` (`single-node`) host ports (`443`, `1514`, `1515`, `9200`, `55000`). Stop the active lab with `bash scripts/down.sh` (or `bash scripts/down.sh --clean` to wipe Docker volumes) before starting another; `up.sh` also checks a per-lab `.soc-lab-stamp` and resets stale cross-lab `single-node_*` volumes automatically.

## Labs at a Glance

| Level | Lab | Focus | Core Stack | Recommended Resources | Guide |
|---|---|---|---|---|---|
| 1 · Beginner | **[Wazuh-labs/beginner-lab](Wazuh-labs/beginner-lab/README.md)** | SIEM fundamentals, `/etc` FIM, SSH brute force & NIDS | Wazuh `v4.14.7` (Indexer, Manager, Dashboard) + Ubuntu `22.04` target (`sshd`, `rsyslogd`, Suricata) | `6 GB+` RAM | [beginner-lab/README.md](Wazuh-labs/beginner-lab/README.md) |
| 2 · Intermediate | **[Wazuh-labs/intermediate-lab](Wazuh-labs/intermediate-lab/README.md)** | Multi-endpoint correlation, custom rules (`100200`–`100243`), CDB IP lists, Nginx probing, plus Windows (Sysmon) & macOS targets | Wazuh `v4.14.7` + `wazuh-interm-web` (`nginx`) + `wazuh-interm-sensor` (`suricata`) + optional Win/macOS agents | `6 GB+` RAM | [intermediate-lab/README.md](Wazuh-labs/intermediate-lab/README.md) |
| 3 · Advanced | **[Wazuh-labs/advanced-lab](Wazuh-labs/advanced-lab/README.md)** | Hash/IP IOC CDB matching, frequency rules (`100300`–`100343`), isolated Python SOAR webhook (`adv-soar-internal`), `firewall-drop` active response, plus Windows & macOS tracks | Wazuh `v4.14.7` + `wazuh-adv-target` + `wazuh-adv-soar` + `wazuh-adv-redteam` + optional Win/macOS agents | `6 GB+` RAM | [advanced-lab/README.md](Wazuh-labs/advanced-lab/README.md) |
| 4 · Full Stack | **[soc-stack-lab](soc-stack-lab/README.md)** | Full detection, threat intel, case management, and live DFIR stack with rotated Wazuh credentials and secret-file API keys | Wazuh `v4.14.7`, Elastic Security & Filebeat `8.19.0`, Suricata `8.0.1` + `tcpdump` PCAP ring, TheHive `5.8`, MISP, Velociraptor `0.77.3` | `24–32 GB` RAM, `100 GB` disk (Linux recommended for host PCAP capture) | [soc-stack-lab/README.md](soc-stack-lab/README.md) |
| 5 · Enterprise Hardened | **[enterprise-soc-lab](enterprise-soc-lab/README.md)** | Hardened Wazuh + mTLS SOAR (per-agent rate limits & retry) + pre-start `authd` password + `auditd` + key-only SSH + pinned digests + Linux/Windows/macOS tracks | Wazuh `v4.14.7`, internal mTLS `wazuh-ent-soar`, `wazuh-ent-target`, `wazuh-ent-redteam`, external Win/macOS/Linux endpoints | `6 GB+` RAM | [enterprise-soc-lab/README.md](enterprise-soc-lab/README.md) |
| Standalone | **[elastic-security-lab](elastic-security-lab/README.md)** | Elastic SIEM, ECS ingestion, KQL hunting, and detection rules | Elasticsearch, Kibana, Filebeat | `6–8 GB` RAM | [elastic-security-lab/README.md](elastic-security-lab/README.md) |
| Standalone | **[security-onion-lab](security-onion-lab/README.md)** | Security Onion NSM VM plus PCAP replay | Security Onion 2.4, Suricata, Zeek, Stenographer | `16 GB+` RAM for VM | [security-onion-lab/README.md](security-onion-lab/README.md) |
| Standalone | **[suricata-lab](suricata-lab/README.md)** | Suricata signatures, Eve JSON, and IDS/IPS triage | Suricata 8, EveBox, Nginx | `2–4 GB` RAM | [suricata-lab/README.md](suricata-lab/README.md) |
| Standalone | **[zeek-lab](zeek-lab/README.md)** | Protocol metadata and behavioral detection | Zeek 7 | `2 GB+` RAM | [zeek-lab/README.md](zeek-lab/README.md) |
| Standalone | **[honeypot-lab](honeypot-lab/README.md)** | Cowrie SSH/Telnet honeypot capturing attacker sessions as JSON | Cowrie, Nginx stream proxy | `1–2 GB` RAM | [honeypot-lab/README.md](honeypot-lab/README.md) |
| Standalone | **[memory-forensics-lab](memory-forensics-lab/README.md)** | Volatility 3 RAM-image triage: processes, network artifacts, injection detection | Volatility 3.28, Python 3.11 | `2–4 GB` RAM | [memory-forensics-lab/README.md](memory-forensics-lab/README.md) |
| Standalone | **[timeline-forensics-lab](timeline-forensics-lab/README.md)** | Plaso super-timeline generation from disk images / artifacts | Plaso `20240308` | `2–4 GB` RAM | [timeline-forensics-lab/README.md](timeline-forensics-lab/README.md) |
| Standalone | **[ossim-lab](ossim-lab/README.md)** | OSSIM appliance SIEM, asset discovery, and vulnerability workflows | OSSIM VM, OpenVAS/GVM, Nmap | `8 GB+` RAM for VM | [ossim-lab/README.md](ossim-lab/README.md) |
| Standalone | **[thehive-cortex-lab](thehive-cortex-lab/README.md)** | Alert and case management with observable analyzers | TheHive 5, Cortex 3 | `6–8 GB` RAM | [thehive-cortex-lab/README.md](thehive-cortex-lab/README.md) |
| Standalone | **[misp-lab](misp-lab/README.md)** | Threat-intelligence IOC lifecycle and feed export | MISP, MariaDB, Redis | `4–6 GB` RAM | [misp-lab/README.md](misp-lab/README.md) |
| Standalone | **[velociraptor-lab](velociraptor-lab/README.md)** | Endpoint hunting, live triage, and VQL artifacts | Velociraptor 0.77 | `2 GB+` RAM | [velociraptor-lab/README.md](velociraptor-lab/README.md) |
| Standalone | **[sigma-yara-hunting-lab](sigma-yara-hunting-lab/README.md)** | Sigma/YARA hunting on synthetic endpoint events | Sigma-style rules, YARA, Python | `2 GB+` RAM | [sigma-yara-hunting-lab/README.md](sigma-yara-hunting-lab/README.md) |
| Standalone | **[soar-automation-lab](soar-automation-lab/README.md)** | n8n SOAR automation & MISP/Cortex/TheHive enrichment workflows | n8n `1.80.3`, isolated enrichment relay | `2 GB+` RAM | [soar-automation-lab/README.md](soar-automation-lab/README.md) |
| Standalone | **[opensearch-graylog-lab](opensearch-graylog-lab/README.md)** | Centralized GELF/Syslog SIEM pipelines and stream alerting | Graylog `6.1.6`, OpenSearch `2.18.0`, MongoDB `7.0.16` | `4–6 GB` RAM | [opensearch-graylog-lab/README.md](opensearch-graylog-lab/README.md) |
| Standalone | **[ad-telemetry-lab](ad-telemetry-lab/README.md)** | Sysmon, Windows Event Forwarding (WEF), and AD attack telemetry pipeline | OpenSearch `2.18.0`, Fluent Bit `3.2.4`, Sysmon & WEF XML | `3–4 GB` RAM | [ad-telemetry-lab/README.md](ad-telemetry-lab/README.md) |

## Progression Overview

```mermaid
flowchart LR
  L1["1. Beginner<br/>Wazuh-labs/beginner-lab"] --> L2["2. Intermediate<br/>Wazuh-labs/intermediate-lab<br/>(Nginx + CDB + 2 Targets)"]
  L2 --> L3["3. Advanced<br/>Wazuh-labs/advanced-lab<br/>(Hash IOCs + Webhook SOAR + Active Response)"]
  L3 --> L4["4. Full SOC Stack<br/>soc-stack-lab<br/>(Elastic + Suricata + TheHive + MISP + Velociraptor)"]
  L4 --> L5["5. Enterprise Hardened<br/>enterprise-soc-lab<br/>(mTLS SOAR + authd + auditd + Cross-Platform)"]
```

## Quick Start

### 1. Beginner Lab (`Wazuh-labs/beginner-lab/`)

```sh
cd SOC-Labs/Wazuh-labs/beginner-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-lab-target` from `https://127.0.0.1` (server `wazuh.manager`), then configure monitoring and run the exercises:

```sh
bash scripts/configure-target-agent.sh
docker exec wazuh-lab-target bash -lc 'WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB /usr/local/bin/wazuh-lab-exercises'
```

- Guides: [beginner-lab/README.md](Wazuh-labs/beginner-lab/README.md) · [beginner-lab/lab-target/README.md](Wazuh-labs/beginner-lab/lab-target/README.md)

### 2. Intermediate Lab (`Wazuh-labs/intermediate-lab/`)

```sh
cd SOC-Labs/Wazuh-labs/intermediate-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-interm-web` and `wazuh-interm-sensor` from `https://127.0.0.1`, then apply custom rules/CDB lists and run the exercises:

```sh
bash scripts/configure-lab.sh
WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

- Guides: [intermediate-lab/README.md](Wazuh-labs/intermediate-lab/README.md) · [intermediate-lab/exercises/README.md](Wazuh-labs/intermediate-lab/exercises/README.md)

### 3. Advanced Lab (`Wazuh-labs/advanced-lab/`)

```sh
cd SOC-Labs/Wazuh-labs/advanced-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-adv-target` from `https://127.0.0.1`, then install IOC lists, custom rules, SOAR webhook integration (plus optional `--active-response`), and run the exercises:

```sh
bash scripts/configure-lab.sh
WAZUH_ADV_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

- Guides: [advanced-lab/README.md](Wazuh-labs/advanced-lab/README.md) · [advanced-lab/exercises/README.md](Wazuh-labs/advanced-lab/exercises/README.md)

### 4. Full Enterprise Stack (`soc-stack-lab/`)

```sh
cd SOC-Labs/soc-stack-lab
bash scripts/validate.sh
cp .env.example .env       # set CAPTURE_IFACE & DOCKER_HOST_IP before setup.sh (or edit .env after)
bash scripts/setup.sh      # generates blank passwords, rotates Wazuh defaults, and prepares vendor/
bash scripts/up.sh
```

After generating API keys in MISP (`https://localhost:8443`) and TheHive (`http://localhost:9000`) and adding them to `.env`:

```sh
bash scripts/configure-wazuh.sh
```

- Guides:
  - [Docker deployment](soc-stack-lab/docs/docker-setup.md)
  - [Endpoint enrollment, Sysmon, custom rules & active response](soc-stack-lab/docs/endpoints-and-integrations.md)
  - [Purple-team walkthrough](soc-stack-lab/docs/purple-team.md)
  - [Kibana 4-panel Lens dashboard](soc-stack-lab/docs/kibana-dashboard.md)
  - [Wireshark display filter cheat sheet](soc-stack-lab/docs/wireshark.md)
  - [Incident report template](soc-stack-lab/docs/incident-report-template.md)

### 5. Enterprise Hardened Lab (`enterprise-soc-lab/`)

```sh
cd SOC-Labs/enterprise-soc-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-ent-target` from `https://127.0.0.1` using `WAZUH_REGISTRATION_PASSWORD` from `.env`, install the enterprise rules (`100400`–`100439`), internal mTLS PKI, `authd.pass`, and `auditd` telemetry, then run the exercises:

```sh
bash scripts/configure-lab.sh
WAZUH_ENT_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

- Guides: [enterprise-soc-lab/README.md](enterprise-soc-lab/README.md) · [architecture-and-hardening.md](enterprise-soc-lab/docs/architecture-and-hardening.md) · [exercises/README.md](enterprise-soc-lab/exercises/README.md)

## Repository Structure

```text
SOC-Labs/
├── README.md
├── Wazuh-labs/
│   ├── README.md                     # 3-tier Wazuh lab progression guide
│   ├── beginner-lab/                 # Starter 4-container Wazuh + Ubuntu/Suricata lab
│   ├── intermediate-lab/             # Multi-endpoint web + sensor lab with custom rules & CDB IPs
│   └── advanced-lab/                 # Hash/IP IOC CDBs, custom SOAR webhook & firewall-drop active response
├── soc-stack-lab/                    # Full Wazuh + Elastic + Suricata + TheHive + MISP + Velociraptor stack
├── enterprise-soc-lab/               # Hardened Wazuh lab (mTLS SOAR, authd, auditd, key-only SSH)
├── ad-telemetry-lab/                 # OpenSearch + Fluent Bit AD and Sysmon telemetry pipeline
├── opensearch-graylog-lab/           # Graylog GELF/Syslog pipelines with OpenSearch storage
├── soar-automation-lab/              # n8n SOAR workflows with isolated MISP/Cortex/TheHive relay
├── elastic-security-lab/             # Elastic SIEM ingestion, KQL hunting and detection rules
├── security-onion-lab/               # Security Onion NSM appliance with PCAP replay
├── suricata-lab/                     # Suricata IDS/IPS signatures and Eve JSON triage
├── zeek-lab/                         # Zeek protocol metadata and behavioural detections
├── ossim-lab/                        # AlienVault OSSIM correlation, assets and vulnerability scans
├── thehive-cortex-lab/               # Case management and observable analyzers
├── misp-lab/                         # MISP threat-intelligence lifecycle and feed export
├── velociraptor-lab/                 # Velociraptor endpoint hunting and VQL artifacts
├── honeypot-lab/                     # Cowrie SSH/Telnet honeypot and captured sessions
├── memory-forensics-lab/             # Volatility 3 RAM-image triage
├── timeline-forensics-lab/           # Plaso super-timeline generation
├── sigma-yara-hunting-lab/           # Sigma/YARA hunting on synthetic endpoint events
└── scripts/                          # validate-all.sh (runs all 20 lab validators)
```

## Repository Tools

From the repository root:

```sh
make validate        # run image-pinning, port-registry, SOC, and pentest validators
make grade           # run offline 13-check self-grading scorecard
make list            # list all 36 labs across both collections
make up LAB=suricata-lab   # start any lab via unified scripts/lab.sh CLI
make check-ports     # verify zero :latest tags and zero port collisions
make lab-of-the-day  # print a random lab and how to start it
make export-results  # collect evidence folders into one archive
make prefetch        # pull base images for offline use
make clean           # stop labs and remove volumes
make backup          # save Docker volumes
make restore         # restore Docker volumes
```

Every lab README has a troubleshooting checklist. See [../docs/ports.md](../docs/ports.md) for the port registry, [../docs/purple-team-tracks.md](../docs/purple-team-tracks.md) for cross-collection attack-to-detect playbooks, and [../docs/glossary.md](../docs/glossary.md) for key terms.

## Validation & Safety Notes

- **Static & Compose validation**: Run `bash scripts/validate.sh` inside any lab directory to verify shell syntax, YAML/Compose configs (including container security posture checks via PyYAML or Ruby fallback), XML rules/templates, Python scripts/unit tests, CDB lists, `.env` permissions/keys, and documentation links without starting containers.
- **Repository-wide SOC validation**: Run `bash SOC-Labs/scripts/validate-all.sh` from the repository root to execute every SOC lab's local validator.
- **Credential & network hygiene**: All labs generate random secrets into gitignored `.env` files (`chmod 600`), restrict derived credential files (`wazuh.yml`, `wazuh_manager.conf`, secret files), avoid inline XML/CLI API tokens, and bind management UIs to `127.0.0.1`. Keep lab hosts on isolated networks and never expose management interfaces to untrusted networks.
- **Safe startup & switching**: `scripts/up.sh` verifies `wazuh.manager` API authentication before restarting `wazuh.dashboard` and resets stale `single-node_*` volumes automatically if switching labs or rotating credentials. Use `bash scripts/down.sh --clean` anytime you want a fresh reset manually.
- **Authorized testing only**: Exercise scripts require explicit authorization flags (`WAZUH_LAB_AUTHORIZED`, `WAZUH_INTERM_AUTHORIZED`, `WAZUH_ADV_AUTHORIZED`, `WAZUH_ENT_AUTHORIZED`, or `SOC_LAB_AUTHORIZED`) and should only be executed inside isolated VMs or containers you own.
