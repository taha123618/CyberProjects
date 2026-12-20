# Wazuh Advanced Lab

An advanced Wazuh `v4.14.7` cross-platform detection engineering, SOAR webhook integration, and automated active-response lab building on [beginner-lab](../beginner-lab/README.md) and [intermediate-lab](../intermediate-lab/README.md). Covers Linux (`wazuh-adv-target`), **Windows** (Sysmon ProcessAccess LSASS, LOLBins, `Temp` FIM, Scheduled Tasks, NetworkConnect CDB IP), and **macOS** (Unified Log, `/tmp` SHA-256 CDB match, `/Users/Shared` drops, LaunchAgents/Daemons FIM).

## Architecture

```mermaid
flowchart LR
  R["wazuh-adv-redteam<br/>(Non-Root Probes)"] -->|"single-node_default"| T["wazuh-adv-target<br/>(Nginx + sshd + Suricata + iptables)"]
  T -->|"Agent TLS 1514/1515"| M["wazuh.manager<br/>(Rules 100300-100343 + CDB)"]
  M -->|"Bearer Secret File<br/>(adv-soar-internal, internal: true)"| S["wazuh-adv-soar<br/>(Non-Root Python Webhook)"]
  M <--> I["wazuh.indexer"] <--> D["wazuh.dashboard<br/>(127.0.0.1:443)"]
```

- **Wazuh Indexer, Manager, and Dashboard (`v4.14.7`)**: Core SIEM stack bound strictly to `127.0.0.1` (`443`, `514`, `9200`, `55000`); agent ingestion/enrollment ports (`1514`, `1515`) default to `127.0.0.1` and are configurable via `WAZUH_AGENT_BIND_IP` for LAN VMs. `scripts/up.sh` checks a per-lab `.soc-lab-stamp` to reset stale cross-lab `single-node_*` volumes automatically and verifies `wazuh-apid` authentication before restarting `wazuh.dashboard`.
- **`wazuh-adv-target`**: Ubuntu `22.04` endpoint running `nginx`, `sshd`, `rsyslogd`, `suricata`, `iptables`, and the Wazuh agent.
- **`wazuh-adv-soar`**: Non-root Python SOAR webhook receiver (`http://wazuh-adv-soar:8080/alerts`, zero host ports published, `cap_drop: ALL`, `no-new-privileges`, `read_only: true`, `pids_limit`/`mem_limit`/`cpus` quotas) isolated on a private `--internal` Docker network (`adv-soar-internal`) shared only with `wazuh.manager`. Fails closed when `SOAR_WEBHOOK_TOKEN` is unset, enforces `10s` socket timeouts, concurrency bounds, per-IP rate limiting, `application/json` validation, and `/data/webhooks.jsonl` rotation.
- **`wazuh-adv-redteam`**: Non-root adversary-simulation container (`curl`, `openssh-client`, `cap_drop: ALL`) attached only to `single-node_default`, isolated from `adv-soar-internal` so multi-container probes trigger cross-host rules and `firewall-drop` without network access to `wazuh-adv-soar`.
- **Native macOS Endpoint (optional, Docker host)**: Native macOS Wazuh agent enrolling via `127.0.0.1` using [configure-macos-agent.sh](endpoints/macos/configure-macos-agent.sh).
- **Windows Endpoint / VM (optional, LAN/Bridge)**: Native Windows Wazuh MSI agent + Sysmon + `Temp` real-time FIM configured via [install-sysmon.ps1](endpoints/windows/install-sysmon.ps1).

## Requirements

- Docker Engine or Docker Desktop (`6 GB+` RAM, Docker Compose v2)
- Linux host: `setup.sh` sets `vm.max_map_count=262144` (requires `sudo`)
- Stop other Wazuh labs before running this lab so ports `443`, `1514`, `1515`, `9200`, and `55000` are free.

## Setup & Deployment

```sh
cd SOC-Labs/Wazuh-labs/advanced-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1` (`admin` / `WAZUH_ADMIN_PASSWORD` from `.env`).
2. Under **Endpoints -> Deploy new agent**, enroll `wazuh-adv-target` (selecting `DEB amd64` or `arm64`, server `wazuh.manager`), and start `/var/ossec/bin/wazuh-control start` inside `wazuh-adv-target`.
3. Install CDB IOC lists (`ioc-ips`, `ioc-hashes`), custom rules (`100300`–`100343`, validated via `/var/ossec/bin/wazuh-analysisd -t`), mode-`640` `/var/ossec/etc/secrets/soar_token`, `custom-webhook.py`, and surgical target monitoring:

   ```sh
   bash scripts/configure-lab.sh
   ```

   To also enable the optional 300-second `firewall-drop` active response on rule `100311`:

   ```sh
   WAZUH_ADV_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-lab.sh --active-response
   ```

4. **Optional Native macOS & Windows Targets**:
   - **macOS (Docker host)**: Install the official macOS Wazuh agent (`v4.14.7`), enroll it to `127.0.0.1`, and run (comment-aware surgical `ossec.conf` update):

     ```sh
     sudo bash endpoints/macos/configure-macos-agent.sh
     ```

   - **Windows (VM or separate LAN host)**: Set `WAZUH_AGENT_BIND_IP=<host-lan-ip>` in `.env` before `bash scripts/setup.sh`, re-run `bash scripts/up.sh`, install the official Windows Wazuh agent (`v4.14.7`) pointing to `<host-lan-ip>`, and run in an elevated PowerShell (ACL-locked `%ProgramData%\SysmonLab`, strict Microsoft Authenticode + `Sysinternals Sysmon` metadata + version `>= 15.0`, optional `-ExpectedSysmonZipSha256`/`-ExpectedConfigSha256`/`-RequirePinnedHashes`):

     ```powershell
     .\endpoints\windows\install-sysmon.ps1
     ```

5. Follow [exercises/README.md](exercises/README.md) to run the Linux, Windows, and macOS advanced exercises and inspect SOAR webhook payloads and active response logs.

## Expected Results

- `wazuh-adv-target` enrolls successfully and `wazuh-analysisd -t` accepts rules `100300`–`100343` with both `ioc-ips` and `ioc-hashes` CDB lists compiled.
- Probes against the IOC hashes and IPs raise the threat-intel rules naming the matched list entry, and frequency rules fire when the configured count is reached within the window.
- The Python SOAR webhook receives one JSON alert per emitted alert at `http://wazuh-adv-soar:8080/alerts`, appends it to `/data/webhooks.jsonl`, and returns `401` for a missing or wrong bearer token.
- `wazuh-adv-redteam` can reach the target on `single-node_default` but **cannot** reach `wazuh-adv-soar`, because `adv-soar-internal` is `internal: true` and shared only with the manager.
- With `--active-response`, rule `100311` triggers `firewall-drop` for 300 seconds on the target, and the block is visible in the active-response log; the optional Windows/macOS tracks produce their counterpart events.

## Security Considerations

- `wazuh-adv-soar` runs non-root with `read_only: true`, `cap_drop: ALL`, zero published host ports, and `adv-soar-internal` (`internal: true`) shared only with `wazuh.manager`; the bearer token is stored in mode-`640` `/var/ossec/etc/secrets/soar_token` rather than XML.
- Active response (`--active-response`) is opt-in and requires `WAZUH_ADV_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK` to prevent accidental host lockouts outside isolated lab containers.

## Troubleshooting

- **Webhook returns `401`**: `configure-lab.sh` writes the bearer token to the mode-`640` `/var/ossec/etc/secrets/soar_token`; re-run it and confirm the integration block references `read-from-secret-file` rather than an inline token.
- **Webhook container fails to write `/data`**: `wazuh-adv-soar` runs as a non-root user. If an older checkout created the `adv-soar-data` volume as `root`, remove it once with `docker volume rm wazuh-advanced-lab_adv-soar-data` and re-run `up.sh`.
- **IOC rules never match**: confirm the CDB entries use the same fields the rules reference, then restart the manager so the lists recompile; validate with `/var/ossec/bin/wazuh-analysisd -t`.
- **`firewall-drop` does nothing**: the response requires `WAZUH_ADV_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK` at configure time, `iptables`/`NET_ADMIN` capability inside `wazuh-adv-target`, and the rule `100311` actually firing.
- **Redteam container can reach the SOAR service**: this is a misconfiguration. Verify `adv-soar-internal` is declared `internal: true` and that `wazuh-adv-redteam` is attached only to `single-node_default`.
- **Frequency rules trigger too eagerly or never**: the counts and `timeframe` are part of the rule definition — tune them for your exercise pace and restart the manager after editing.
- **Port conflicts with another Wazuh lab**: stop other tiers with `bash scripts/down.sh --clean` before starting this one.

## Stop the Lab

```sh
bash scripts/down.sh          # stop containers, keep volumes
bash scripts/down.sh --clean  # stop containers and remove volumes
```

> If upgrading from an older checkout where `adv-soar-data` was previously created under `root`, remove that volume once (`docker volume rm wazuh-advanced-lab_adv-soar-data`) so non-root `wazuh-adv-soar` owns `/data`.

Next tier: [Enterprise SOC Stack (soc-stack-lab)](../../soc-stack-lab/README.md).

## References & Further Learning

- [Wazuh Active Response](https://documentation.wazuh.com/current/user-manual/capabilities/active-response/index.html)
- [Wazuh Integrations](https://documentation.wazuh.com/current/user-manual/manager/manual-integration.html)
- [SigmaHQ Rules](https://github.com/SigmaHQ/sigma)
