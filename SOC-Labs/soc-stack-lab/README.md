# SOC & DFIR Home Lab

Wazuh, Elastic Security, Suricata, TheHive, MISP and Velociraptor on one Docker host.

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

## Requirements
- Linux host (WSL2 may not capture real LAN traffic), Docker Engine with Compose v2, git, openssl
- 24-32 GB RAM, 4+ CPU cores (8 recommended), 100 GB disk
- Free ports: 443, 514/udp, 1514, 1515, 5601, 8000, 8080, 8443, 8889, 9000, 9200, 9201, 55000

## Quick start
1. `bash scripts/setup.sh` (creates `.env`)
2. Edit `.env`: set `CAPTURE_IFACE` and `DOCKER_HOST_IP` for your host. See the [Docker deployment guide](docs/docker-setup.md) for Linux and macOS instructions.
3. `bash scripts/setup.sh` again
4. `bash scripts/up.sh` (or one module: `bash scripts/up.sh wazuh`). Start `wazuh` before `elastic`.
5. First logins (below), then create API keys:
   - MISP: your profile, Auth keys
   - TheHive: create an organisation and an analyst user, then that user's API key
6. Put both keys in `.env`, then `bash scripts/configure-wazuh.sh`

## Access

| Tool | URL | Login |
|---|---|---|
| Wazuh | https://localhost | admin / value shown by vendor setup (change after first login) |
| Kibana | http://localhost:5601 | elastic / `ELASTIC_PASSWORD` |
| TheHive | http://localhost:9000 | initial vendor credential (rotate after first login) |
| MISP | https://localhost:8443 | admin@admin.test / `MISP_ADMIN_PASSWORD` |
| Velociraptor | https://localhost:8889 | admin / `VELOCIRAPTOR_PASSWORD` |

TheHive may need a (free) Community license; see StrangeBee's license docs.

Web UIs defined here bind to 127.0.0.1. Wazuh and MISP use their upstream port bindings, which listen on all interfaces. Keep the host on an isolated lab network. From another machine use `ssh -L`.

## Endpoints
See the [endpoint enrollment and integrations guide](docs/endpoints-and-integrations.md) for Linux/Windows Wazuh agents, Sysmon, Velociraptor clients, and Wazuh integrations.

## Test the pipeline
See [docs/purple-team.md](docs/purple-team.md).

## Docs
- [Docker deployment and service setup](docs/docker-setup.md)
- [Endpoint enrollment and integrations](docs/endpoints-and-integrations.md)
- [Purple-team walkthrough](docs/purple-team.md)
- [Incident report template](docs/incident-report-template.md)
- [Wireshark filters](docs/wireshark.md)
- [Kibana dashboard](docs/kibana-dashboard.md)
