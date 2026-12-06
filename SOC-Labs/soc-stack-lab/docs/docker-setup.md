# Docker deployment

This guide deploys the repository's Docker-based SOC stack. It does not enroll
endpoints or run the purple-team test; those steps are documented separately.

## Requirements and host support

- Docker Engine with Docker Compose v2, Git, and OpenSSL.
- At least 24 GB RAM available to Docker, 4 CPU cores, and 100 GB free disk
  space are recommended for the full stack.
- Linux is recommended, especially when capturing traffic from a physical
  network interface. Suricata and tcpdump use `network_mode: host`, which
  behaves differently under Docker Desktop's Linux VM and may not see the
  Mac's physical network traffic.
- The stack uses `vm.max_map_count=262144` on Linux. `scripts/setup.sh` applies
  this setting. On macOS the script skips the host sysctl change; Docker
  Desktop manages its Linux VM.

## 1. Start Docker and check prerequisites

Start Docker Engine or Docker Desktop, then confirm the daemon is available:

```sh
docker info
docker compose version
git --version
openssl version
```

If `docker info` cannot connect to the daemon, start Docker before continuing.
The setup script requires Docker to create its shared network and generate the
Wazuh indexer certificates.

## 2. Create and configure `.env`

From the repository root, initialize the environment file:

```sh
bash scripts/setup.sh
```

The first run copies `.env.example` to `.env`, generates passwords, and exits.
Keep `.env` private; it is ignored by Git and should not be committed.

Edit these host-specific values in `.env`:

```dotenv
CAPTURE_IFACE=your_interface
DOCKER_HOST_IP=your_host_lan_ipv4
```

On Linux, find the interface and its IPv4 address with:

```sh
ip -br link
ip -4 addr show dev eth0
```

Replace `eth0` with the interface used by the host. On macOS, the default
interface and its address can be found with:

```sh
route -n get default
ipconfig getifaddr en0
```

Use the interface name shown by the default route and the host's LAN IPv4
address. Docker Desktop may not expose that interface to the Suricata container
for physical-network capture; use a Linux Docker host for that capability.

Run setup again to prepare the Docker network, download the upstream Wazuh and
MISP Compose projects, apply the repository overrides, and generate required
certificates:

```sh
bash scripts/setup.sh
```

## 3. Start the services

Start the full stack from the repository root:

```sh
bash scripts/up.sh
```

The script starts modules in this order: Wazuh, Suricata/packet capture,
Elastic/Kibana/Filebeat, TheHive, MISP, and Velociraptor. Start Wazuh before
Elastic because Filebeat reads Wazuh's Docker log volume.

To start selected modules, pass their names:

```sh
bash scripts/up.sh wazuh
bash scripts/up.sh suricata
bash scripts/up.sh elastic
bash scripts/up.sh thehive
bash scripts/up.sh misp
bash scripts/up.sh velociraptor
```

The Wazuh and MISP Compose projects are downloaded under `vendor/` during setup.
The other services use the Compose definitions in `elastic/`, `suricata/`,
`thehive/`, and `velociraptor/`. MISP's override file extends the upstream MISP
Compose project and is not intended to run by itself.

## 4. Configure Wazuh integrations

After the services are running:

1. Sign in to MISP and create an Auth key.
2. Sign in to TheHive, create an organisation and analyst user, then create an
   API key for that user.
3. Put the keys in `.env` as `MISP_API_KEY` and `THEHIVE_API_KEY`.
4. Install the integration scripts, rules, and Wazuh configuration:

```sh
bash scripts/configure-wazuh.sh
```

To also enable the optional 10-minute firewall-drop response for MISP-matched
IP alerts, run:

```sh
SOC_LAB_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-wazuh.sh --active-response
```

See [purple-team walkthrough](./purple-team.md) for what the response does and
where it applies. Do not enable automatic blocking outside an isolated lab
without first validating the rules and affected endpoint.

## 5. Open the dashboards

| Service | Address |
|---|---|
| Wazuh | <https://localhost> |
| Kibana | <http://localhost:5601> |
| TheHive | <http://localhost:9000> |
| MISP | <https://localhost:8443> |
| Velociraptor | <https://localhost:8889> |

Use the passwords from `.env` where applicable. Change any vendor-provided
default credentials during initial setup. The browser may warn about
self-signed certificates for Wazuh and MISP.

Web UI port bindings and the published Wazuh/MISP ports are described in the
Compose files. Keep this stack on an isolated lab network; do not expose its
management interfaces directly to the public internet.

## Stop services

Stop the containers while preserving their Docker volumes and data:

```sh
bash scripts/down.sh
```

## Troubleshooting

- **Docker daemon unavailable:** Start Docker Engine/Desktop and confirm
  `docker info` succeeds, then rerun setup.
- **Linux Elasticsearch/OpenSearch bootstrap checks:** Confirm
  `vm.max_map_count` is at least `262144`; rerun `bash scripts/setup.sh`.
- **Port already allocated:** Stop the other service using the port listed in
  the Compose files, or adjust the port mapping before startup.
- **Suricata sees no traffic:** Confirm `CAPTURE_IFACE` matches the Linux
  interface carrying the traffic. Traffic from other hosts must pass through
  the capture point or be mirrored to it. Docker Desktop may not provide
  physical-interface capture.
- **Wazuh integrations not active:** Confirm both API keys are set in `.env`,
  Wazuh is running, and rerun `bash scripts/configure-wazuh.sh`.

Static repository and Compose validation can be run with:

```sh
bash scripts/validate.sh
```

This validation does not start containers or verify the integrations live.
