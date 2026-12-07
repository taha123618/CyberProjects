# Wazuh Intermediate Lab

A multi-endpoint intermediate Wazuh `v4.14.7` lab building on [beginner-lab](../beginner-lab/README.md). It adds custom detection rules, CDB threat-intel lists, Nginx web attack telemetry, cross-container attack correlation across two monitored Ubuntu `22.04` endpoints, and native **Windows** (Sysmon + PowerShell + Registry + NetworkConnect) and **macOS** (Unified Log + LaunchAgents/LaunchDaemons FIM) endpoint tracks.

## Architecture

- **Wazuh Indexer, Manager, and Dashboard (`v4.14.7`)**: Core SIEM stack bound strictly to `127.0.0.1` (`443`, `514`, `9200`, `55000`); agent ingestion/enrollment ports (`1514`, `1515`) default to `127.0.0.1` and are configurable via `WAZUH_AGENT_BIND_IP` for LAN VMs.
- **`wazuh-interm-web`**: Ubuntu `22.04` web endpoint running `nginx`, `sshd`, `rsyslogd`, and the Wazuh agent.
- **`wazuh-interm-sensor`**: Ubuntu `22.04` sensor/client endpoint running `suricata`, `sshd`, `rsyslogd`, and the Wazuh agent.
- **Native macOS Endpoint (optional, Docker host)**: Native macOS Wazuh agent enrolling via `127.0.0.1` using [configure-macos-agent.sh](endpoints/macos/configure-macos-agent.sh) for Unified Logs and LaunchAgent/LaunchDaemon FIM.
- **Windows Endpoint / VM (optional, LAN/Bridge)**: Native Windows Wazuh MSI agent + Sysmon configured via [install-sysmon.ps1](endpoints/windows/install-sysmon.ps1).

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
3. Apply custom rules (`100200`–`100242`), compile the `malicious-ips` CDB list, and configure agent log/FIM ingestion on both Ubuntu endpoints:
   ```sh
   bash scripts/configure-lab.sh
   ```
4. **Optional Native macOS & Windows Targets**:
   - **macOS (Docker host)**: Install the official macOS Wazuh agent (`v4.14.7`), enroll it to `127.0.0.1`, and run:
     ```sh
     sudo bash endpoints/macos/configure-macos-agent.sh
     ```
   - **Windows (VM or separate LAN host)**: Set `WAZUH_AGENT_BIND_IP=<host-lan-ip>` in `.env` before `bash scripts/setup.sh`, re-run `bash scripts/up.sh`, install the official Windows Wazuh agent (`v4.14.7`) pointing to `<host-lan-ip>`, and run in an elevated PowerShell:
     ```powershell
     .\endpoints\windows\install-sysmon.ps1
     ```
5. Follow [exercises/README.md](exercises/README.md) to run and verify all Linux, Windows, and macOS intermediate detection exercises.

## Stop the Lab

```sh
bash scripts/down.sh
```

Next tier: [Wazuh Advanced Lab](../advanced-lab/README.md).
