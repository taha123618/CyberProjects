# SOC & DFIR Home Lab

Wazuh, Elastic Security, Suricata, TheHive, MISP, and Velociraptor on one Docker host (`SOC-Labs/soc-stack-lab/`).

> Status: repository files are complete and syntax-checked. Deployment, credentials, endpoint enrollment, and live testing remain manual.

## Architecture

```mermaid
flowchart LR
  E[Endpoints] -->|Wazuh agent| W[Wazuh]
  E -->|Velociraptor client| V[Velociraptor]
  N[Network] --> S[Suricata]
  N --> P[tcpdump / PCAP] --> WS[Wireshark]
  S -->|eve.json| W
  W <-->|indicator lookup| M[MISP]
  W -->|level 10+| H[TheHive]
  S --> F[Filebeat]
  W --> F --> K[Elasticsearch / Kibana]
```

## Repository structure

```text
SOC-Labs/soc-stack-lab/
├── .env.example                 # Template for host settings, secrets, and API keys
├── README.md
├── docs/                        # Deployment, enrollment, hunting, and reporting guides
├── elastic/                     # Elasticsearch, Kibana, and Filebeat (8.19.0)
├── endpoints/                   # Linux Wazuh snippet and Windows Sysmon installer
├── misp/                        # Compose override for upstream misp-docker
├── scripts/                     # setup, up, down, configure-wazuh, validate, simulate_attack
├── suricata/                    # Suricata 8.0.1, local.rules, and netshoot tcpdump PCAP ring
├── thehive/                     # TheHive 5.8, Cassandra 4.1, and Elasticsearch index
├── velociraptor/                # Velociraptor server 0.77.3
└── wazuh/                       # Compose override, custom rules, integrations, active response
```

## Requirements

- Linux host (Docker Desktop / WSL2 may not capture real LAN traffic), Docker Engine with Compose v2, `git`, `openssl`
- 24-32 GB RAM, 4+ CPU cores (8 recommended), 100 GB free disk
- Free ports: `443`, `514/udp`, `1514`, `1515`, `5601`, `8000`, `8080`, `8443`, `8889`, `9000`, `9200`, `9201`, `55000`

## Quick start

Run all commands from `SOC-Labs/soc-stack-lab/`:

```sh
cd SOC-Labs/soc-stack-lab
```

1. Validate repository syntax and required files (optional pre-flight):
   ```sh
   bash scripts/validate.sh
   ```
2. Prepare `.env`, credentials, Docker network, and upstream Compose projects:
   ```sh
   bash scripts/setup.sh
   ```
   `setup.sh` copies `.env.example` to `.env` if absent, parses `.env` via an explicit key allowlist, populates any blank secrets (including `WAZUH_ADMIN_PASSWORD` and `WAZUH_API_PASSWORD`), rotates Wazuh vendor defaults (`internal_users.yml`, `wazuh.yml`, `docker-compose.yml`), enforces `chmod 600` on `.env`, `vendor/misp-docker/.env`, and non-Linux TLS keys, creates `soc-net`, clones pinned upstream Wazuh/MISP repositories into `vendor/`, and generates certificates.
3. Edit `.env` to set `CAPTURE_IFACE` and `DOCKER_HOST_IP` for your host (see [Docker deployment](docs/docker-setup.md) for Linux and macOS commands), then re-run `bash scripts/setup.sh` if you changed host values so overrides pick them up.
4. Start the stack (starts `wazuh` before `elastic`, or pass one module name such as `bash scripts/up.sh wazuh`):
   ```sh
   bash scripts/up.sh
   ```
   `up.sh` checks a `.soc-lab-stamp` volume guard to prevent cross-lab/credential volume conflicts, syncs OpenSearch `securityadmin.sh`, fails fast on `wazuh-analysisd` crashes, and waits for `wazuh-apid` (`200`) before restarting `wazuh.dashboard`.
5. Log in to MISP and TheHive (table below) to create API keys:
   - **MISP**: profile -> Auth keys (`MISP_API_KEY`)
   - **TheHive**: create an organisation and an analyst user, then create that user's API key (`THEHIVE_API_KEY`)
6. Put both keys in `.env`, then configure Wazuh rules and integrations (stores API keys in mode-`640` `/var/ossec/etc/secrets/{misp,thehive}_api_key` files referenced via `<api_key>read-from-secret-file</api_key>`, validates rules with `wazuh-analysisd -t`, and restarts sequentially):
   ```sh
   bash scripts/configure-wazuh.sh
   ```
7. Stop containers (or use `--clean` to remove volumes before switching to another Wazuh lab):
   ```sh
   bash scripts/down.sh          # Stop containers, preserve Docker volumes
   bash scripts/down.sh --clean  # Stop containers and remove Docker volumes
   ```

## Access, ports, and default credentials

| Tool | URL | Host Port / Bind | Default Login |
|---|---|---|---|
| Wazuh Dashboard | `https://localhost` | `127.0.0.1:443` | `admin` / `WAZUH_ADMIN_PASSWORD` (from `.env`, rotated by `setup.sh`) |
| Kibana | `http://localhost:5601` | `127.0.0.1:5601` | `elastic` / `ELASTIC_PASSWORD` |
| Elasticsearch (SOC) | `http://localhost:9201` | `127.0.0.1:9201` | `elastic` / `ELASTIC_PASSWORD` |
| TheHive | `http://localhost:9000` | `127.0.0.1:9000` | initial vendor credential (rotate after first login) |
| MISP | `https://localhost:8443` | `127.0.0.1:8443` (`8080` HTTP) | `admin@admin.test` / `MISP_ADMIN_PASSWORD` |
| Velociraptor GUI | `https://localhost:8889` | `127.0.0.1:8889` | `admin` / `VELOCIRAPTOR_PASSWORD` |
| Velociraptor Client | `https://<DOCKER_HOST_IP>:8000/` | `${DOCKER_HOST_IP}:8000` | Client certificate enrollment |

TheHive may require a free Community license; see StrangeBee's licensing documentation.

Web UIs defined in the Compose files and in the Wazuh/MISP overrides (via `!override`) bind to `127.0.0.1` (and `${DOCKER_HOST_IP}:8000` for Velociraptor client traffic). Keep the host on an isolated lab network; from another machine, access localhost-bound UIs via `ssh -L`.

## Endpoints

See the [endpoint enrollment and integrations guide](docs/endpoints-and-integrations.md) for Linux/Windows Wazuh agents, Sysmon, Velociraptor clients, custom Wazuh rules, and active response.

## Test the pipeline

See the [purple-team walkthrough](docs/purple-team.md).

## Docs

- [Docker deployment and service setup](docs/docker-setup.md)
- [Endpoint enrollment and integrations](docs/endpoints-and-integrations.md)
- [Purple-team walkthrough](docs/purple-team.md)
- [Incident report template](docs/incident-report-template.md)
- [Wireshark filters](docs/wireshark.md)
- [Kibana dashboard](docs/kibana-dashboard.md)
