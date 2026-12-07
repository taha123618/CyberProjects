# SOC Labs

Modular, Docker-based Security Operations Center (SOC) and Digital Forensics & Incident Response (DFIR) home labs. Progress from a starter single-endpoint Wazuh lab through multi-endpoint custom detections, automated SOAR webhooks and active response, up to the full six-tool enterprise SOC stack.

> All labs bind management UIs to `127.0.0.1` by default and share upstream `wazuh-docker` (`single-node`) host ports (`443`, `1514`, `1515`, `9200`, `55000`). Stop the active lab with `bash scripts/down.sh` before starting another.

## Labs at a Glance

| Level | Lab | Focus | Core Stack | Recommended Resources | Guide |
|---|---|---|---|---|---|
| 1 · Starter | **[Wazuh-lab](Wazuh-lab/README.md)** | SIEM fundamentals, `/etc` FIM, SSH brute force & NIDS | Wazuh `v4.14.7` (Indexer, Manager, Dashboard) + Ubuntu `22.04` target (`sshd`, `rsyslogd`, Suricata) | `6 GB+` RAM | [Wazuh-lab/README.md](Wazuh-lab/README.md) |
| 2 · Intermediate | **[Wazuh-intermediate-lab](Wazuh-intermediate-lab/README.md)** | Multi-endpoint correlation, custom rules (`100200`–`100221`), CDB IP lists, Nginx probing | Wazuh `v4.14.7` + `wazuh-interm-web` (`nginx`) + `wazuh-interm-sensor` (`suricata`) | `6 GB+` RAM | [Wazuh-intermediate-lab/README.md](Wazuh-intermediate-lab/README.md) |
| 3 · Advanced | **[Wazuh-advanced-lab](Wazuh-advanced-lab/README.md)** | Hash/IP IOC CDB matching, frequency rules, custom Python SOAR webhook & `firewall-drop` active response | Wazuh `v4.14.7` + `wazuh-adv-target` (`nginx`, `suricata`, `iptables`) + `wazuh-adv-soar` (Python webhook) | `6 GB+` RAM | [Wazuh-advanced-lab/README.md](Wazuh-advanced-lab/README.md) |
| 4 · Full Stack | **[soc-stack-lab](soc-stack-lab/README.md)** | Full detection, threat intel, case management, and live DFIR stack | Wazuh `v4.14.7`, Elastic Security & Filebeat `8.19.0`, Suricata `8.0.1` + `tcpdump` PCAP ring, TheHive `5.8`, MISP, Velociraptor `0.77.3` | `24–32 GB` RAM, `100 GB` disk (Linux recommended for host PCAP capture) | [soc-stack-lab/README.md](soc-stack-lab/README.md) |

## Progression Overview

```mermaid
flowchart LR
  L1["1. Starter<br/>Wazuh-lab"] --> L2["2. Intermediate<br/>Wazuh-intermediate-lab<br/>(Nginx + CDB + 2 Targets)"]
  L2 --> L3["3. Advanced<br/>Wazuh-advanced-lab<br/>(Hash IOCs + Webhook SOAR + Active Response)"]
  L3 --> L4["4. Full SOC Stack<br/>soc-stack-lab<br/>(Elastic + Suricata + TheHive + MISP + Velociraptor)"]
```

## Quick Start

### 1. Starter Lab (`Wazuh-lab/`)

```sh
cd SOC-Labs/Wazuh-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-lab-target` from `https://127.0.0.1` (server `wazuh.manager`), then configure monitoring and run the exercises:

```sh
bash scripts/configure-target-agent.sh
docker exec wazuh-lab-target bash -lc 'WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB /usr/local/bin/wazuh-lab-exercises'
```

- Guides: [Wazuh-lab/README.md](Wazuh-lab/README.md) · [Wazuh-lab/lab-target/README.md](Wazuh-lab/lab-target/README.md)

### 2. Intermediate Lab (`Wazuh-intermediate-lab/`)

```sh
cd SOC-Labs/Wazuh-intermediate-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-interm-web` and `wazuh-interm-sensor` from `https://127.0.0.1`, then apply custom rules/CDB lists and run the exercises:

```sh
bash scripts/configure-lab.sh
WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

- Guides: [Wazuh-intermediate-lab/README.md](Wazuh-intermediate-lab/README.md) · [Wazuh-intermediate-lab/exercises/README.md](Wazuh-intermediate-lab/exercises/README.md)

### 3. Advanced Lab (`Wazuh-advanced-lab/`)

```sh
cd SOC-Labs/Wazuh-advanced-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Enroll `wazuh-adv-target` from `https://127.0.0.1`, then install IOC lists, custom rules, SOAR webhook integration (plus optional `--active-response`), and run the exercises:

```sh
bash scripts/configure-lab.sh
WAZUH_ADV_AUTHORIZED=I_OWN_THIS_LAB bash scripts/run-exercises.sh --yes
```

- Guides: [Wazuh-advanced-lab/README.md](Wazuh-advanced-lab/README.md) · [Wazuh-advanced-lab/exercises/README.md](Wazuh-advanced-lab/exercises/README.md)

### 4. Full Enterprise Stack (`soc-stack-lab/`)

```sh
cd SOC-Labs/soc-stack-lab
bash scripts/validate.sh
bash scripts/setup.sh      # creates .env on first run; set CAPTURE_IFACE & DOCKER_HOST_IP, then re-run
bash scripts/setup.sh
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

## Repository Structure

```text
SOC-Labs/
├── README.md
├── Wazuh-lab/                        # Starter 4-container Wazuh + Ubuntu/Suricata lab
├── Wazuh-intermediate-lab/           # Multi-endpoint web + sensor lab with custom rules & CDB IPs
├── Wazuh-advanced-lab/               # Hash/IP IOC CDBs, custom SOAR webhook & firewall-drop active response
└── soc-stack-lab/                    # Full Wazuh + Elastic + Suricata + TheHive + MISP + Velociraptor stack
```

## Validation & Safety Notes

- **Static & Compose validation**: Run `bash scripts/validate.sh` inside any lab directory to verify shell syntax, YAML/Compose configs, XML rules/templates, Python scripts, CDB lists, `.env` permissions/keys, and documentation links without starting containers.
- **Credential & network hygiene**: All labs generate random secrets into gitignored `.env` files (`chmod 600`) and bind web UIs to `127.0.0.1`. Keep lab hosts on isolated networks and never expose management interfaces to untrusted networks.
- **Authorized testing only**: Exercise scripts require explicit authorization flags (`WAZUH_LAB_AUTHORIZED`, `WAZUH_INTERM_AUTHORIZED`, `WAZUH_ADV_AUTHORIZED`, or `SOC_LAB_AUTHORIZED`) and should only be executed inside isolated VMs or containers you own.
