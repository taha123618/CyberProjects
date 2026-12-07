# Wazuh Intermediate Lab

A multi-endpoint intermediate Wazuh `v4.14.7` lab building on [beginner-lab](../beginner-lab/README.md). It adds custom detection rules, CDB threat-intel lists, Nginx web attack telemetry, and cross-container attack correlation across two monitored Ubuntu `22.04` endpoints.

## Architecture

- **Wazuh Indexer, Manager, and Dashboard (`v4.14.7`)**: Core SIEM stack bound strictly to `127.0.0.1`.
- **`wazuh-interm-web`**: Ubuntu `22.04` web endpoint running `nginx`, `sshd`, `rsyslogd`, and the Wazuh agent.
- **`wazuh-interm-sensor`**: Ubuntu `22.04` sensor/client endpoint running `suricata`, `sshd`, `rsyslogd`, and the Wazuh agent.

## Requirements

- Docker Engine or Docker Desktop (`6 GB+` RAM, Docker Compose v2)
- Linux host: `setup.sh` sets `vm.max_map_count=262144` (requires `sudo`)
- Stop other Wazuh labs before running this lab so ports `443`, `1514`, `1515`, `9200`, and `55000` are free.

## Setup & Deployment

```sh
cd SOC-Labs/Wazuh-labs/intermediate-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1` (`admin` / `WAZUH_ADMIN_PASSWORD` from `.env`).
2. Under **Endpoints -> Deploy new agent**, enroll both `wazuh-interm-web` and `wazuh-interm-sensor` (selecting `DEB amd64` or `arm64`, server `wazuh.manager`), and start `/var/ossec/bin/wazuh-control start` inside each container.
3. Apply custom rules (`100200`–`100221`), compile the `malicious-ips` CDB list, and configure agent log/FIM ingestion on both endpoints:
   ```sh
   bash scripts/configure-lab.sh
   ```
4. Follow [exercises/README.md](exercises/README.md) to run and verify all three intermediate detection exercises.

## Stop the Lab

```sh
bash scripts/down.sh
```

Next tier: [Wazuh Advanced Lab](../advanced-lab/README.md).
