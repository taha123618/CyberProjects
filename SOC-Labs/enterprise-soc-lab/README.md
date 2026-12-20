# Enterprise Production SOC Home Lab

## Purpose & Objectives

- Demonstrate production-grade Wazuh engineering controls: mTLS SOAR, per-agent rate limits, `authd` pre-start password, `auditd`, key-only SSH, pinned image digests.
- Provide Linux, Windows, and macOS endpoint tracks with hardened collection (Sysmon, ScriptBlock logging, Unified Log).
- Serve as the capstone for the Wazuh lab progression (beginner → intermediate → advanced → enterprise).

A standalone, security-hardened Wazuh `v4.14.7` **Enterprise Production SOC Homelab** under `SOC-Labs/enterprise-soc-lab/`. Built separately from `Wazuh-labs/` and `soc-stack-lab/` to demonstrate production cybersecurity engineering controls across Linux (`auditd` + FIM + Suricata + hardened Nginx/SSH), Windows (`Sysmon` + PowerShell ScriptBlockLogging + Authenticode verification), and macOS (`Unified Log` + `LaunchAgents` + `sudoers`).

> All management endpoints (`443`, `514`, `9200`, `55000`) bind strictly to `127.0.0.1`. Share host ports carefully: stop any other running Wazuh lab with `bash scripts/down.sh --clean` when switching labs (`scripts/up.sh` also maintains a `.soc-lab-stamp` volume guard to detect and reset stale cross-lab or mismatched-credential `single-node_*` volumes automatically).

## Architecture

| Component | Role |
|---|---|
| `wazuh.manager` / `wazuh.indexer` / `wazuh.dashboard` | Hardened `v4.14.7` SIEM stack on `127.0.0.1` |
| `wazuh-ent-target` | Ubuntu endpoint with `auditd`, Suricata, key-only SSH, hardened Nginx |
| `wazuh-ent-soar` | Non-root mTLS Python SOAR webhook on the internal-only `enterprise-siem-internal` bridge |
| `wazuh-ent-redteam` | Isolated, non-root adversary simulation container (loopback-only) |
| External endpoints (Windows/macOS) | Optional Sysmon, ScriptBlock, and Unified Log telemetry tracks |

See [docs/architecture-and-hardening.md](docs/architecture-and-hardening.md) for the full trust-boundary and certificate-flow diagram.

## Prerequisites

- Docker Engine / Docker Desktop with Compose v2
- **Minimum**: 6 GB RAM, 4 CPU cores, 20 GB disk
- Stop any other running Wazuh lab first (`bash scripts/down.sh --clean`)

## Security Engineering Highlights

- **Internal Mutual-TLS (mTLS) SOAR Pipeline**: Wazuh Manager authenticates to `wazuh-ent-soar` over HTTPS (`TLS >= 1.2`, client cert `CERT_REQUIRED`) on a private, egress-blocked Docker bridge (`enterprise-siem-internal`, `internal: true`). Bearer tokens live in `mode 640` secret files instead of XML or CLI arguments. `server.py` enforces `10s` socket timeouts, a `32`-connection concurrency semaphore, and per-`agent.id` sliding-window rate limits (preventing one noisy endpoint from starving alerts from other agents), while `custom-mtls-webhook.py` uses bounded exponential backoff on HTTP `429`/`5xx`.
- **Least-Privilege & Hardened Containers**:
  - `wazuh-ent-soar` and `wazuh-ent-redteam` run non-root (`10001`, `10002`), `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, and strict `pids_limit`/`mem_limit`/`cpus` quotas.
  - `wazuh-ent-target` uses key-only SSH (`PasswordAuthentication no`, `PermitRootLogin no`, `AllowUsers labops`), hardened Nginx headers, Linux `auditd` syscall rules, and dropped unnecessary capabilities.
- **Authenticated Agent Enrollment**: `setup.sh` sets `<use_password>yes</use_password>` before port `1515` starts, `up.sh` stages `/var/ossec/etc/authd.pass` (`WAZUH_REGISTRATION_PASSWORD`) prior to manager startup, and `configure-lab.sh` replaces `<auth>` in-place (avoiding duplicate `<auth>` blocks) even when exposing `1514`/`1515` on `WAZUH_AGENT_BIND_IP` for remote Windows/Linux VMs.
- **Pinned Base Images & Signature Checks**: Dockerfiles pin verified `ubuntu:22.04@sha256:...` digests; [install-sysmon-enterprise.ps1](endpoints/windows/install-sysmon-enterprise.ps1) requires elevated Admin, stages files in ACL-locked `%ProgramData%\SysmonLab` with reparse-point checks, verifies Microsoft Authenticode + `Sysinternals Sysmon` product metadata + version `>= 15.0`, supports `-RequirePinnedHashes`, and performs comment-aware surgical `ossec.conf` updates.
- **Detection + False-Positive Tuning + Tests**: Custom rules (`100400`–`100439`) include level `0` suppression rules (`100409` narrowed to `/tmp/.X11-unix/X\d+` on generic FIM `550`/`554` so it never mutes `100403` volatile script drops, `100429`, `100439`), `100434`->`100432` correlation via `<if_matched_sid>`, Compose security posture checks in [validate.sh](scripts/validate.sh) (with Ruby YAML fallback when `PyYAML` is absent), and automated unit/mTLS round-trip tests in [test_enterprise_soc.py](tests/test_enterprise_soc.py).

See [architecture-and-hardening.md](docs/architecture-and-hardening.md) for architecture and hardening details.

```mermaid
flowchart LR
  R["wazuh-ent-redteam<br/>(UID 10002)"] -->|"Probes"| T["wazuh-ent-target<br/>(Key-Only SSH, Nginx, Suricata, auditd)"]
  T -->|"Agent TLS + authd Password"| M["wazuh.manager"]
  M -->|"mTLS TLSv1.2+ + Secret File Token<br/>(enterprise-siem-internal, internal: true)"| S["wazuh-ent-soar<br/>(UID 10001)"]
  M <--> I["wazuh.indexer"] <--> D["wazuh.dashboard<br/>(127.0.0.1:443)"]
```

## Quick Start

```sh
cd SOC-Labs/enterprise-soc-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

`scripts/up.sh` guards against stale cross-lab volumes via `.soc-lab-stamp`, stages `authd.pass`, fails fast if `wazuh-analysisd` crashes, and waits for `wazuh-apid` (`200`) before restarting `wazuh.dashboard` to prevent `ERROR3099`.

1. Open `https://127.0.0.1` (`admin` / `WAZUH_ADMIN_PASSWORD` from `.env`).
2. Under **Endpoints -> Deploy new agent**, enroll `wazuh-ent-target` using the generated registration password `WAZUH_REGISTRATION_PASSWORD` from `.env`, then start `/var/ossec/bin/wazuh-control start`.
3. Configure enterprise rules (validated with `wazuh-analysisd -t`), in-place `<auth>` enforcement, `authd.pass`, mTLS certs, and target monitoring:

   ```sh
   bash scripts/configure-lab.sh
   ```

   Optional active response (`firewall-drop`, 300s on rule `100411`):

   ```sh
   WAZUH_ENT_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-lab.sh --active-response
   ```

4. **Optional Cross-Platform Endpoints** (all endpoint scripts perform comment-aware surgical `ossec.conf` updates):
   - **External Linux VM**: `sudo bash endpoints/linux/configure-linux-enterprise.sh`
   - **macOS (Docker host via `127.0.0.1`)**: `sudo bash endpoints/macos/configure-macos-enterprise.sh`
   - **Windows VM (set `WAZUH_AGENT_BIND_IP` in `.env` before `setup.sh`, supply `WAZUH_REGISTRATION_PASSWORD` during agent install)**: run elevated PowerShell `.\endpoints\windows\install-sysmon-enterprise.ps1` (supports `-ExpectedSysmonZipSha256`, `-ExpectedConfigSha256`, and `-RequirePinnedHashes` for deterministic pinning)
5. Verify runtime segmentation, PKI, and container health with `bash scripts/healthcheck.sh`, run exercises per [exercises/README.md](exercises/README.md), and manage SHA-256 verified backups with `bash scripts/backup.sh` and `bash scripts/restore.sh <archive>`.

## Expected Results

- `bash scripts/healthcheck.sh` reports `PASS` for PKI verification, every expected container, and the segmentation check — `wazuh-ent-redteam` must **fail** to reach `https://wazuh-ent-soar:8443/health`, which the script asserts as success.
- `openssl verify -CAfile certs/ca/ca.crt ...` validates the CA, server, and manager client certificates generated by `setup.sh`.
- `wazuh-ent-target` enrolls using `WAZUH_REGISTRATION_PASSWORD` and appears as an active agent in the dashboard; `authd.pass` and key-only SSH (`AllowUsers labops`) are in effect.
- The enterprise rules `100400`–`100439` fire on the exercise telemetry, `100434` correlates into `100432`, level-0 rules `100409`/`100429`/`100439` suppress only their intended noise, and the optional `firewall-drop` response blocks the triggering source for 300 seconds.
- `bash scripts/backup.sh` produces a SHA-256 verified archive, and `bash scripts/restore.sh <archive>` restores it with matching checksums; `python3 -m unittest discover tests` passes.

## Troubleshooting

- **Dashboard shows `ERROR3099` after startup**: `up.sh` restarts `wazuh.dashboard` only after `wazuh-apid` returns `200`. If it still appears, wait for the API and restart only the dashboard service (`wazuh.dashboard`) with your Compose project, or re-check `WAZUH_ADMIN_PASSWORD`/`WAZUH_API_PASSWORD` in `.env`.
- **Agent enrollment fails on port `1515`**: `authd.pass` must be staged before the manager starts. Re-run `bash scripts/up.sh`, and confirm `WAZUH_REGISTRATION_PASSWORD` matches the value the endpoint supplies.
- **Remote Windows/Linux VM cannot reach the manager**: set `WAZUH_AGENT_BIND_IP` to the host's lab IP before `setup.sh`, then re-run `bash scripts/up.sh`; `1514`/`1515` otherwise stay loopback-only.
- **Sysmon install refuses to continue**: the script requires elevation, a Microsoft Authenticode signature, `Sysinternals Sysmon` metadata, and version `>= 15.0`. Offline or modified archives fail by design — either use the official download or supply `-ExpectedSysmonZipSha256`/`-ExpectedConfigSha256` with `-RequirePinnedHashes`.
- **macOS endpoint captures no Unified Log events**: grant the terminal/agent Full Disk Access, then re-run `sudo bash endpoints/macos/configure-macos-enterprise.sh`.
- **SOAR webhook returns `401`/`429`**: the bearer token lives in the mode-`640` secret file, and per-agent rate limits reject bursts. Confirm `configure-lab.sh` wrote the secret and that the emitting agent is not exceeding the sliding window.
- **Stale cross-lab volumes**: the `.soc-lab-stamp` guard clears mismatched `single-node_*` volumes; if a lab switch still conflicts, `bash scripts/down.sh --clean` first.
- **Restore rejects the archive**: restore verifies SHA-256 before unpacking. Use the archive produced by `backup.sh` unmodified, or re-create it.

## Stop the Lab

```sh
bash scripts/down.sh          # Stop containers, preserve volumes
bash scripts/down.sh --clean  # Stop containers and remove Docker volumes (recommended before switching labs)
```

## References & Further Learning

- [Wazuh Docker Deployment](https://documentation.wazuh.com/current/deployment-options/docker/wazuh-container.html)
- [NIST SP 800-53 Rev. 5](https://csrc.nist.gov/pubs/sp/800/53/r5/upd1/final)
- [MITRE ATT&CK](https://attack.mitre.org/)
