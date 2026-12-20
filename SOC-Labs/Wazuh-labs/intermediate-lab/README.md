# Wazuh Intermediate Lab

A multi-endpoint intermediate Wazuh `v4.14.7` lab building on [beginner-lab](../beginner-lab/README.md). It adds custom detection rules, CDB threat-intel lists, Nginx web attack telemetry, cross-container attack correlation across two monitored Ubuntu `22.04` endpoints, and native **Windows** (Sysmon + PowerShell + Registry + NetworkConnect) and **macOS** (Unified Log + LaunchAgents/LaunchDaemons FIM) endpoint tracks.

## Architecture

```mermaid
flowchart LR
  U["Analyst Browser<br/>(https://127.0.0.1:443)"] --> D["wazuh.dashboard"]
  D <--> M["wazuh.manager<br/>(Rules 100200-100243 + CDB)"]
  M <--> I["wazuh.indexer"]
  W["wazuh-interm-web<br/>(Nginx + sshd + Agent)"] -->|"1514/1515"| M
  S["wazuh-interm-sensor<br/>(Suricata + sshd + Agent)"] -->|"1514/1515"| M
  O["Optional Native macOS / Windows Endpoints"] -->|"1514/1515"| M
```

- **Wazuh Indexer, Manager, and Dashboard (`v4.14.7`)**: Core SIEM stack bound strictly to `127.0.0.1` (`443`, `514`, `9200`, `55000`); agent ingestion/enrollment ports (`1514`, `1515`) default to `127.0.0.1` and are configurable via `WAZUH_AGENT_BIND_IP` for LAN VMs. `scripts/up.sh` checks a per-lab `.soc-lab-stamp` to clear stale cross-lab `single-node_*` volumes automatically and verifies `wazuh-apid` authentication before restarting `wazuh.dashboard`.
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
3. Apply custom rules (`100200`–`100243`), install the `malicious-ips` CDB list (compiled automatically by `wazuh-analysisd` on restart and validated with `/var/ossec/bin/wazuh-analysisd -t`), and configure agent log/FIM ingestion via comment-aware surgical `ossec.conf` updates on both Ubuntu endpoints:

   ```sh
   bash scripts/configure-lab.sh
   ```

4. **Optional Native macOS & Windows Targets**:
   - **macOS (Docker host)**: Install the official macOS Wazuh agent (`v4.14.7`), enroll it to `127.0.0.1`, and run (performs a comment-aware surgical update of `/Library/Ossec/etc/ossec.conf` without breaking Wazuh `os_xml` comments/commands):

     ```sh
     sudo bash endpoints/macos/configure-macos-agent.sh
     ```

   - **Windows (VM or separate LAN host)**: Set `WAZUH_AGENT_BIND_IP=<host-lan-ip>` in `.env` before `bash scripts/setup.sh`, re-run `bash scripts/up.sh`, install the official Windows Wazuh agent (`v4.14.7`) pointing to `<host-lan-ip>`, and run in an elevated PowerShell (stages in ACL-locked `%ProgramData%\SysmonLab`, verifies Microsoft Authenticode + `Sysinternals Sysmon` metadata + version `>= 15.0`, and supports optional `-ExpectedSysmonZipSha256`, `-ExpectedConfigSha256`, and `-RequirePinnedHashes`):

     ```powershell
     .\endpoints\windows\install-sysmon.ps1
     ```

5. Follow [exercises/README.md](exercises/README.md) to run and verify all Linux, Windows, and macOS intermediate detection exercises.

## Expected Results

- `wazuh-interm-web` and `wazuh-interm-sensor` both appear as **Active** agents, and `wazuh-analysisd -t` accepts the `100200`–`100243` ruleset with the compiled `malicious-ips` CDB list.
- The Nginx probing and SSH exercises trigger the custom rules (rather than only the stock `57xx` rules), and repeated attempts from the same source correlate into the higher-severity rule across the two endpoints.
- Requests from an address in the `malicious-ips` CDB list raise the threat-intel rule naming that list, while the same request from a non-listed source does not.
- Suricata alerts from `wazuh-interm-sensor` and web access logs from `wazuh-interm-web` are both searchable in the dashboard under their respective agent names.
- With the optional endpoints configured, Sysmon and macOS Unified Log events appear under their own agent entries in the same rule set.

## Security Considerations

- Management ports (`443`, `514`, `9200`, `55000`) bind strictly to `127.0.0.1`; keep `WAZUH_AGENT_BIND_IP=127.0.0.1` unless enrolling a LAN VM on an isolated lab subnet.
- Generated secrets live in gitignored `.env` (`chmod 600`), and exercise scripts require explicit `WAZUH_INTERM_AUTHORIZED=I_OWN_THIS_LAB` confirmation.

## Troubleshooting

- **Only one agent enrolls**: each endpoint needs its own enrollment command; verify `/var/ossec/bin/wazuh-control status` inside both `wazuh-interm-web` and `wazuh-interm-sensor` and re-enroll the missing one matching `amd64`/`arm64`.
- **Custom rules never fire**: run `bash scripts/configure-lab.sh` **after** both agents are active, and confirm the rules were accepted with `/var/ossec/bin/wazuh-analysisd -t`. A rejected ruleset silently leaves stock detection in place.
- **CDB threat-intel matches nothing**: rules look the list up on different fields — `dest_ip` for outbound traffic, `srcip` for SSH activity, and `win.eventdata.destinationIp` for Windows network events — so the exercise must generate the matching event type. The manager also needs a restart after the list changes so it compiles; check `/var/ossec/etc/lists/malicious-ips`.
- **Nginx access logs not ingested**: `configure-lab.sh` adds `/var/log/nginx/access.log` and `auth.log` collection surgically; re-run it if you enrolled the agents before configuring.
- **Windows or macOS agent cannot reach the manager**: set `WAZUH_AGENT_BIND_IP=<host-lan-ip>` in `.env` before `setup.sh` and re-run `up.sh`; ports `1514`/`1515` are loopback-only by default.
- **Sysmon setup rejected on Windows**: the script enforces Microsoft Authenticode, `Sysinternals Sysmon` metadata, and version `>= 15.0`; use the official archive or supply the pinning flags.
- **Port conflicts with another Wazuh lab**: stop other tiers with `bash scripts/down.sh --clean` before starting this one.

## Stop the Lab

```sh
bash scripts/down.sh          # stop containers, keep volumes
bash scripts/down.sh --clean  # stop containers and remove volumes
```

Next tier: [Wazuh Advanced Lab](../advanced-lab/README.md).

## References & Further Learning

- [Wazuh Custom Rules](https://documentation.wazuh.com/current/user-manual/ruleset/rules/custom.html)
- [Wazuh CDB Lists](https://documentation.wazuh.com/current/user-manual/ruleset/cdb-list.html)
- [Microsoft Sysmon](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon)
