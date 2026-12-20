# Wazuh Lab

A separate, isolated four-container Wazuh 4.14 single-node lab (`wazuh.indexer`, `wazuh.manager`, `wazuh.dashboard`, and `wazuh-lab-target` running Ubuntu 22.04 with the Wazuh agent and Suricata).

## Architecture

```mermaid
flowchart LR
  U["Analyst Browser<br/>(https://127.0.0.1:443)"] --> D["wazuh.dashboard"]
  D <--> M["wazuh.manager"]
  M <--> I["wazuh.indexer"]
  T["wazuh-lab-target<br/>(Ubuntu 22.04 + sshd + Suricata + Agent)"] -->|"Agent TLS 1514/1515"| M
```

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

## Expected Results

- `wazuh.manager` lists `wazuh-lab-target` as an **Active** agent shortly after `/var/ossec/bin/wazuh-control start` inside the target.
- The SSH brute-force exercise produces authentication-failure and brute-force alerts from the stock `sshd` ruleset, grouped per source IP in **Security events**.
- The FIM exercise raises alerts for the modified file under `/etc` with the old and new checksum, and the change is visible in the file integrity view.
- The NIDS exercise surfaces Suricata `eve.json` alerts in the dashboard, proving the target's IDS log is ingested through the agent.
- `docker compose ps` shows `wazuh.indexer`, `wazuh.manager`, `wazuh.dashboard`, and `wazuh-lab-target` running, and `https://127.0.0.1` accepts the `admin` login.

Validate repository files and resolved Compose configuration without starting
containers or pulling images:

```bash
bash scripts/validate.sh
```

## Troubleshooting

- **`up.sh` fails with `max virtual memory areas vm.max_map_count` (Linux)**: run `sudo sysctl -w vm.max_map_count=262144` and re-run `bash scripts/up.sh`.
- **Port `443`, `9200`, or `55000` already in use**: another Wazuh lab is running. Stop it with `bash scripts/down.sh --clean` first; all tiers share these host ports.
- **Dashboard shows `ERROR3099`**: `up.sh` restarts the dashboard only after the manager API answers. Wait for `wazuh-apid`, then restart just the dashboard service (`wazuh.dashboard`) with your Compose project rather than restarting the whole stack.
- **Agent stays `Never connected`**: re-enroll inside `wazuh-lab-target` matching the container architecture (`amd64`/`arm64`), and verify `wazuh.manager` resolves on the Docker network before starting the agent.
- **No FIM or Suricata events after enrollment**: re-run `bash scripts/configure-target-agent.sh`, which applies the `/etc` real-time FIM, `auth.log`, and `eve.json` configuration before the exercises.
- **`.env` rejected on re-run**: retained non-empty passwords must satisfy Wazuh's complexity rules. Blank them to let `setup.sh` generate new credentials, or set compliant ones.
- **Stale volumes after switching labs**: the `.soc-lab-stamp` guard clears mismatched `single-node_*` volumes; if it still conflicts, `bash scripts/down.sh --clean`.

## Stop the Lab

Stop the lab (pass `--clean` to also remove Docker volumes):

```bash
bash scripts/down.sh
bash scripts/down.sh --clean
```

Next tier: [Wazuh Intermediate Lab](../intermediate-lab/README.md).

## References & Further Learning

- [Wazuh Quickstart](https://documentation.wazuh.com/current/quickstart.html)
- [Wazuh Ruleset](https://documentation.wazuh.com/current/user-manual/ruleset/index.html)
- [MITRE ATT&CK](https://attack.mitre.org/)
