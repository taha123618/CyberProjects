# Wazuh Lab

A separate, isolated four-container Wazuh 4.14 single-node lab (`wazuh.indexer`, `wazuh.manager`, `wazuh.dashboard`, and `wazuh-lab-target` running Ubuntu 22.04 with the Wazuh agent and Suricata).

## Requirements

- Docker Engine or Docker Desktop
- Docker Compose v2
- 6 GB RAM minimum for Docker Desktop
- Linux host: setup sets `vm.max_map_count=262144` (requires `sudo`)

## Setup

```bash
cd SOC-Labs/Wazuh-labs/beginner-lab
bash scripts/setup.sh
bash scripts/up.sh
```

This lab is independent of [soc-stack-lab](../../soc-stack-lab/README.md) and the other tiers in [Wazuh-labs](../README.md). Setup clones the official Wazuh Docker repository under `vendor/`, configures loopback-only host port bindings (including custom `WAZUH_DASHBOARD_PORT`), restricts `wazuh.yml` file permissions (`0600` on macOS, `0640` GID `1000` on Linux), and verifies certificate generation.
Setup may run one-shot helper containers to generate certificates and the
admin password hash; it does not start the persistent lab services. On startup,
`scripts/up.sh` checks a per-lab `.soc-lab-stamp` (automatically clearing stale
`single-node_*` volumes if switching from another lab or rotating credentials),
applies indexer security, verifies `wazuh.manager` API authentication before
restarting `wazuh.dashboard`, and then builds and starts `wazuh-lab-target`.

Only Wazuh service ports are published, and they bind to `127.0.0.1`; the
target publishes no host ports. Do not change the services to host networking.

Access the dashboard at `https://127.0.0.1:<dashboard-port>` (default `443`)
with username `admin` and the generated `WAZUH_ADMIN_PASSWORD` from `.env`.
Keep `.env` private; it is excluded from Git and setup sets mode `600`.
Setup also generates the Wazuh API service password. If retaining an existing
`.env`, both non-empty passwords must meet Wazuh's complexity requirements;
leave them blank only for a new lab to have setup generate new credentials.

## Target and exercises

Follow [lab-target/README.md](lab-target/README.md) to enroll the Wazuh agent,
configure `/etc` FIM, read Suricata `eve.json`, and run:

- SSH brute-force detection
- File integrity monitoring
- Network IDS detection

### Runtime Steps (Once Docker Desktop Is Started)

1. Finish setup and start all four containers (`wazuh.indexer`, `wazuh.manager`, `wazuh.dashboard`, `wazuh-lab-target`):
   ```sh
   cd SOC-Labs/Wazuh-labs/beginner-lab
   bash scripts/setup.sh
   bash scripts/up.sh
   ```
2. Open the Wazuh Dashboard (`https://127.0.0.1`, user `admin`, password `WAZUH_ADMIN_PASSWORD` from `.env`), generate the DEB enrollment command for `wazuh.manager` (matching `amd64` or `arm64`), install it inside `wazuh-lab-target`, and start the agent with `/var/ossec/bin/wazuh-control start`.
3. Configure `/etc` real-time FIM, `/var/log/auth.log`, and `/var/log/suricata/eve.json`, then run the exercises:
   ```sh
   bash scripts/configure-target-agent.sh
   docker exec wazuh-lab-target bash -lc 'WAZUH_LAB_AUTHORIZED=I_OWN_THIS_LAB /usr/local/bin/wazuh-lab-exercises'
   ```

Validate repository files and resolved Compose configuration without starting
containers or pulling images:

```bash
bash scripts/validate.sh
```

Stop the lab (pass `--clean` to also remove Docker volumes):

```bash
bash scripts/down.sh
bash scripts/down.sh --clean
```

Next tier: [Wazuh Intermediate Lab](../intermediate-lab/README.md).
