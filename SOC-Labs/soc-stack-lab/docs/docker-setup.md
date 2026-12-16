# Docker deployment

This guide deploys the Docker-based SOC stack under `SOC-Labs/soc-stack-lab/`. It does not enroll endpoints or run the purple-team test; those steps are covered in [endpoint enrollment and integrations](./endpoints-and-integrations.md) and [purple-team walkthrough](./purple-team.md).

## Requirements and host support

- Docker Engine with Docker Compose v2, `git`, and `openssl`.
- **24-32 GB RAM** available to Docker, 4+ CPU cores (8 recommended), and 100 GB free disk space.
- Linux is recommended when capturing traffic from a physical network interface. Suricata (`soc-suricata`) and tcpdump (`soc-pcap`) use `network_mode: host`, which inside Docker Desktop's Linux VM may not see a macOS host's physical network traffic.
- Elasticsearch and Wazuh indexer require `vm.max_map_count=262144`. On Linux, `scripts/setup.sh` writes `/etc/sysctl.d/99-soc-lab.conf` and applies `sysctl -w vm.max_map_count=262144`. On macOS, `setup.sh` skips the host `sysctl` change because Docker Desktop manages its own Linux VM.

## Architecture and services

| Component | Compose definition | Key containers / versions | Network & ports |
|---|---|---|---|
| Shared bridge network | Created by `scripts/setup.sh` | `soc-net` (external Docker network) | Shared between Wazuh, TheHive, MISP, Velociraptor |
| Wazuh | `vendor/wazuh-docker/single-node` + [wazuh override](../wazuh/docker-compose.override.yml) | Upstream `wazuh-docker` `v4.14.7` (`wazuh.manager`, `wazuh.dashboard`, `wazuh.indexer`) | `soc-net`, `127.0.0.1:443`, `1514` (TCP/UDP), `1515`, `9200`, `55000` |
| Elastic Security & Filebeat | [elastic/docker-compose.yml](../elastic/docker-compose.yml) | `soc-elasticsearch`, `soc-kibana`, `soc-filebeat` (`8.19.0`) | internal plane + masquerade-disabled `edge` bridge, `127.0.0.1:5601` (Kibana), `127.0.0.1:9201:9200` (ES; `9200` is used by Wazuh indexer) |
| Suricata & PCAP capture | [suricata/docker-compose.yml](../suricata/docker-compose.yml) | `soc-suricata` (`jasonish/suricata:8.0.1`), `soc-pcap` (`nicolaka/netshoot:v0.13`) | `network_mode: host`; writes `suricata/logs/eve.json` and `pcaps/capture.pcap*` |
| TheHive 5 | [thehive/docker-compose.yml](../thehive/docker-compose.yml) | `soc-thehive` (`strangebee/thehive:5.8`), `soc-cassandra` (`cassandra:4.1`), `soc-thehive-index` (`elasticsearch:8.19.0`) | internal plane + `edge` bridge + `soc-net`, `127.0.0.1:9000:9000`; attachments stored in volume `thehive-files` (`/data/files`, no MinIO container) |
| MISP | `vendor/misp-docker` + [misp override](../misp/docker-compose.override.yml) | Upstream `MISP/misp-docker` (pinned commit `e440a17fd5f86a6cf6df51d06ce115a223fb40f0`) | `soc-net` (`misp-nginx`), `127.0.0.1:8080:8080`, `127.0.0.1:8443:8443` |
| Velociraptor | [velociraptor/docker-compose.yml](../velociraptor/docker-compose.yml) | `soc-velociraptor` (`ghcr.io/velocidex/velociraptor-server:0.77.3`) | `soc-net` + `edge` bridge, `${DOCKER_HOST_IP}:8000:8000` (clients; deliberate LAN bind, set `DOCKER_HOST_IP=127.0.0.1` for single-host), `127.0.0.1:8889:8889` (GUI) |

## 1. Start Docker and check prerequisites

From `SOC-Labs/soc-stack-lab/`, start Docker Engine or Docker Desktop and confirm the prerequisites:

```sh
cd SOC-Labs/soc-stack-lab
docker info
docker compose version
git --version
openssl version
```

`scripts/setup.sh` requires a running Docker daemon to create `soc-net` and run the Wazuh indexer certificate generator.

## 2. Create and configure `.env`

Initialize `.env` and provision the stack prerequisites from [`.env.example`](../.env.example):

```sh
bash scripts/setup.sh
```

`setup.sh` runs in a single idempotent pass:

- Copies `.env.example` to `.env` if missing, parses `.env` using an explicit key allowlist (never `source`s untrusted shell code), populates any blank secrets (`WAZUH_ADMIN_PASSWORD`, `WAZUH_API_PASSWORD`, `ELASTIC_PASSWORD`, `KIBANA_PASSWORD`, `KIBANA_ENCRYPTION_KEY`, `THEHIVE_SECRET`, `VELOCIRAPTOR_PASSWORD`, `MISP_ADMIN_PASSWORD`), and enforces `chmod 600` on `.env`. Keep `.env` private; it is ignored by Git.
- Applies `vm.max_map_count=262144` on Linux.
- Creates the `soc-net` Docker network and local directories (`vendor/`, `pcaps/`, `suricata/logs/`, `velociraptor/etc/`, `velociraptor/datastore/`).
- Clones `wazuh/wazuh-docker` (`v4.14.7`) into `vendor/wazuh-docker` and `MISP/misp-docker` into `vendor/misp-docker`.
- Copies `wazuh/docker-compose.override.yml`, writes `SOC_ROOT` into `vendor/wazuh-docker/single-node/.env`, rotates Wazuh vendor defaults (`SecretPassword` -> `WAZUH_ADMIN_PASSWORD`, `MyS3cr37P450r.*-` -> `WAZUH_API_PASSWORD`, plus `internal_users.yml` and `wazuh.yml`), and generates Wazuh indexer TLS certificates.
- Copies `misp/docker-compose.override.yml`, configures `BASE_URL=https://localhost:8443`, `NGINX_HTTP_PORT=8080`, `NGINX_HTTPS_PORT=8443`, `ADMIN_PASSWORD`, enforces `chmod 600` on `vendor/misp-docker/.env` (and non-Linux `vendor/misp-docker/ssl/key.pem`), and generates a self-signed certificate under `vendor/misp-docker/ssl/`.

Edit these host-specific values in `.env` for your machine (either before running `setup.sh`, or afterwards followed by a quick re-run of `bash scripts/setup.sh`):

```dotenv
CAPTURE_IFACE=your_interface
DOCKER_HOST_IP=your_host_lan_ipv4
```

On Linux, find the interface and its IPv4 address with:

```sh
ip -br link
ip -4 addr show dev eth0
```

Replace `eth0` with your active interface. On macOS, inspect the default route and interface IP:

```sh
route -n get default
ipconfig getifaddr en0
```

## 3. Start the services

Start the full stack from `SOC-Labs/soc-stack-lab/`:

```sh
bash scripts/up.sh
```

`up.sh` starts modules in this order: `wazuh`, `suricata`, `elastic`, `thehive`, `misp`, and `velociraptor`. For `wazuh`, `up.sh` checks a `.soc-lab-stamp` volume guard (automatically resetting stale cross-lab or mismatched-credential `single-node_*` volumes), runs OpenSearch `securityadmin.sh` so rotated passwords take effect, fails fast if `wazuh-analysisd` crashes, and waits for `wazuh-apid` (`200`) before restarting `wazuh.dashboard`. Wazuh must start before `elastic` because `soc-filebeat` mounts the external Docker volume `single-node_wazuh_logs` created by Wazuh, alongside `../suricata/logs` ([elastic/filebeat.yml](../elastic/filebeat.yml)); `elastic/docker-compose.yml` passes Elasticsearch setup credentials to `curl` via stdin (`-K -` / `-d @-`) rather than command-line flags. After starting `suricata`, `up.sh` runs `suricata-update` inside `soc-suricata` and restarts the container.

To start selected modules:

```sh
bash scripts/up.sh wazuh
bash scripts/up.sh suricata
bash scripts/up.sh elastic
bash scripts/up.sh thehive
bash scripts/up.sh misp
bash scripts/up.sh velociraptor
```

The `soc-pcap` container writes a ring buffer of 10 PCAP files (100 MB each) to `SOC-Labs/soc-stack-lab/pcaps/capture.pcap*`.

## 4. Configure Wazuh integrations

After Wazuh, MISP, and TheHive are running:

1. Sign in to MISP (`https://localhost:8443`) as `admin@admin.test` using `MISP_ADMIN_PASSWORD` from `.env`, and create an Auth key.
2. Sign in to TheHive (`http://localhost:9000`), create an organisation and an analyst user, then generate an API key for that user.
3. Add both keys to `.env` as `MISP_API_KEY` and `THEHIVE_API_KEY`.
4. Install the integration scripts, mode-`640` API key secret files (`/var/ossec/etc/secrets/{misp,thehive}_api_key`), custom rules (validated with `wazuh-analysisd -t`), and Wazuh manager configuration:

```sh
bash scripts/configure-wazuh.sh
```

To also enable the optional 600-second `firewall-drop` active response for MISP-matched IP alerts (rule `100502`):

```sh
SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-wazuh.sh --active-response
```

See the [purple-team walkthrough](./purple-team.md) for where the block executes and why it should only be enabled in an isolated lab.

## 5. Open the dashboards

| Service | Address |
|---|---|
| Wazuh | <https://localhost> |
| Kibana | <http://localhost:5601> |
| TheHive | <http://localhost:9000> |
| MISP | <https://localhost:8443> |
| Velociraptor | <https://localhost:8889> |

Use the credentials from `.env` where applicable and rotate any vendor-provided initial passwords during first login. Browsers will warn about self-signed certificates for Wazuh and MISP. Keep this stack on an isolated lab network and never expose management interfaces to the public internet.

## Stop services

Stop all containers while preserving Docker volumes and persisted data, or pass `--clean` to remove Docker volumes before switching to another Wazuh lab:

```sh
bash scripts/down.sh          # Preserve Docker volumes
bash scripts/down.sh --clean  # Also remove Docker volumes
```

## Troubleshooting

- **Docker daemon unavailable:** Start Docker Engine or Docker Desktop and verify `docker info` succeeds before rerunning `setup.sh`.
- **Linux Elasticsearch / Wazuh indexer bootstrap checks fail:** Confirm `vm.max_map_count` is at least `262144` (`sysctl vm.max_map_count`) and rerun `bash scripts/setup.sh`.
- **Port already allocated:** Stop any conflicting service or adjust the conflicting host port mapping before running `up.sh`.
- **Suricata sees no traffic:** Confirm `CAPTURE_IFACE` matches the Linux interface carrying lab traffic, and verify VM traffic is routed through or mirrored to the host. Docker Desktop on macOS may not expose physical-interface traffic to `soc-suricata`.
- **Wazuh integrations not active:** Confirm `MISP_API_KEY` and `THEHIVE_API_KEY` are populated in `.env`, verify `wazuh.manager` is running, and rerun `bash scripts/configure-wazuh.sh`.

Run static repository checks at any time from `SOC-Labs/soc-stack-lab/`:

```sh
bash scripts/validate.sh
```

`validate.sh` checks shell syntax, Python compilation, XML well-formedness, required files, and placeholder secrets; it does not start containers or test live integrations.
