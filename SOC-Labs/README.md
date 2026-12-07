# SOC Labs

Modular, Docker-based Security Operations Center (SOC) and Digital Forensics & Incident Response (DFIR) home labs. Choose the lightweight four-container Wazuh starter lab or the full six-tool enterprise SOC stack.

> Both labs bind management UIs to `127.0.0.1` by default and share upstream `wazuh-docker` (`single-node`) host ports (`443`, `1514`, `1515`, `9200`, `55000`). Stop one lab with `bash scripts/down.sh` before starting the other.

## Labs at a Glance

| Lab | Purpose | Core Stack | Recommended Resources | Guide |
|---|---|---|---|---|
| **[Wazuh-lab](Wazuh-lab/README.md)** | Focused SIEM, FIM, and NIDS starter lab | Wazuh `v4.14.7` (Indexer, Manager, Dashboard) + Ubuntu `22.04` target (`sshd`, `rsyslogd`, Suricata `6.0.4`, Wazuh agent) | `6 GB+` RAM | [Wazuh-lab/README.md](Wazuh-lab/README.md) |
| **[soc-stack-lab](soc-stack-lab/README.md)** | Full detection, threat intel, case management, and live DFIR stack | Wazuh `v4.14.7`, Elastic Security & Filebeat `8.19.0`, Suricata `8.0.1` + `tcpdump` PCAP ring, TheHive `5.8` + Cassandra `4.1`, MISP, Velociraptor `0.77.3` | `24–32 GB` RAM, `100 GB` disk (Linux recommended for host packet capture) | [soc-stack-lab/README.md](soc-stack-lab/README.md) |

## Progression Overview

```mermaid
flowchart LR
  subgraph L1["1. Starter Lab (Wazuh-lab/)"]
    W1[Wazuh Single-Node] <--> T1[Ubuntu Target + Suricata]
  end

  subgraph L2["2. Full SOC & DFIR Stack (soc-stack-lab/)"]
    E[Endpoints] -->|Wazuh Agent| W2[Wazuh Manager]
    E -->|Velociraptor Client| V[Velociraptor]
    S[Suricata + tcpdump PCAPs] -->|eve.json| W2
    W2 <-->|custom-misp.py| M[MISP]
    W2 -->|level 10+ / custom-thehive.py| H[TheHive 5]
    W2 --> F[Filebeat] --> K[Elasticsearch / Kibana]
    S --> F
  end

  L1 -. "Scale up to full TI, IR & DFIR" .-> L2
```

## Quick Start

### Option A: Starter Lab (`Wazuh-lab/`)

```sh
cd SOC-Labs/Wazuh-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Then enroll `wazuh-lab-target` from `https://127.0.0.1` (server `wazuh.manager`), configure monitoring, and run the three detection exercises (SSH brute force, real-time `/etc` FIM, and Suricata NIDS):

```sh
bash scripts/configure-target-agent.sh
docker exec wazuh-lab-target bash -lc 'WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB /usr/local/bin/wazuh-lab-exercises'
```

- Detailed instructions: [Wazuh-lab/README.md](Wazuh-lab/README.md) · [Wazuh-lab/lab-target/README.md](Wazuh-lab/lab-target/README.md)

### Option B: Full Enterprise Stack (`soc-stack-lab/`)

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
├── Wazuh-lab/
│   ├── README.md
│   ├── docker-compose.yml              # Ubuntu 22.04 target + Suricata container
│   ├── docker-compose.override.yml     # Wazuh Manager network attachment
│   ├── lab-target/                     # Dockerfile, bootstrap, sshd config, Suricata rules, exercises
│   └── scripts/                        # setup, up, down, apply-indexer-security, configure-target-agent, validate
└── soc-stack-lab/
    ├── README.md
    ├── docs/                           # Architecture, integrations, hunting, dashboard, and report docs
    ├── elastic/                        # Elasticsearch, Kibana, and Filebeat (8.19.0)
    ├── endpoints/                      # Linux Wazuh snippet and Windows Sysmon installer
    ├── misp/                           # Compose override for pinned MISP/misp-docker
    ├── scripts/                        # setup, up, down, configure-wazuh, simulate_attack, validate
    ├── suricata/                       # Suricata 8.0.1, local.rules, and netshoot tcpdump PCAP ring
    ├── thehive/                        # TheHive 5.8, Cassandra 4.1, and Elasticsearch index
    ├── velociraptor/                   # Velociraptor server 0.77.3
    └── wazuh/                          # Compose override, custom rules, MISP/TheHive integrations, active response
```

## Validation & Safety Notes

- **Static & Compose validation**: Run `bash scripts/validate.sh` inside either lab directory to verify shell syntax, YAML/Compose configs, XML rules/templates, Python integrations, `.env` permissions/keys, and documentation links without starting containers.
- **Credential & network hygiene**: Both labs generate strong random secrets into gitignored `.env` files (`chmod 600`) and bind web UIs to `127.0.0.1`. Keep lab hosts on isolated networks and never expose management interfaces to untrusted networks.
- **Authorized testing only**: Simulation scripts require explicit authorization flags (`WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB` or `SOC_LAB_AUTHORIZED=I_OWN_THIS_LAB`) and should only be executed inside VMs or containers you own.
