# Enterprise Production SOC Home Lab

A standalone, security-hardened Wazuh `v4.14.7` **Enterprise Production SOC Homelab** under `SOC-Labs/enterprise-soc-lab/`. Built separately from `Wazuh-labs/` and `soc-stack-lab/` to demonstrate production cybersecurity engineering controls across Linux (`auditd` + FIM + Suricata + hardened Nginx/SSH), Windows (`Sysmon` + PowerShell ScriptBlockLogging + Authenticode verification), and macOS (`Unified Log` + `LaunchAgents` + `sudoers`).

> All management endpoints (`443`, `514`, `9200`, `55000`) bind strictly to `127.0.0.1`. Share host ports carefully: stop any other running Wazuh lab with `bash scripts/down.sh` before starting this lab.

## Security Engineering Highlights

- **Internal Mutual-TLS (mTLS) SOAR Pipeline**: Wazuh Manager authenticates to `wazuh-ent-soar` over HTTPS (`TLS >= 1.2`, client cert `CERT_REQUIRED`) on a private, egress-blocked Docker bridge (`enterprise-siem-internal`, `internal: true`). Bearer tokens live in `mode 640` secret files instead of XML or CLI arguments.
- **Least-Privilege & Hardened Containers**:
  - `wazuh-ent-soar` and `wazuh-ent-redteam` run non-root (`10001`, `10002`), `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, and strict `pids_limit`/`mem_limit`/`cpus` quotas.
  - `wazuh-ent-target` uses key-only SSH (`PasswordAuthentication no`, `PermitRootLogin no`, `AllowUsers labops`), hardened Nginx headers, Linux `auditd` syscall rules, and dropped unnecessary capabilities.
- **Authenticated Agent Enrollment**: Enables Wazuh `authd` password enforcement (`WAZUH_REGISTRATION_PASSWORD` in `/var/ossec/etc/authd.pass`) even when exposing `1514`/`1515` on `WAZUH_AGENT_BIND_IP` for remote Windows/Linux VMs.
- **Pinned Base Images & Signature Checks**: Dockerfiles pin verified `ubuntu:22.04@sha256:...` digests; [install-sysmon-enterprise.ps1](endpoints/windows/install-sysmon-enterprise.ps1) validates Microsoft Authenticode signatures and Sysmon XML structure before running Sysmon.
- **Detection + False-Positive Tuning + Tests**: Custom rules (`100400`–`100439`) include level `0` suppression rules (`100409`, `100429`, `100439`) and automated unit/mTLS round-trip tests in [test_enterprise_soc.py](tests/test_enterprise_soc.py).

See [architecture-and-hardening.md](docs/architecture-and-hardening.md) for architecture and hardening details.

## Quick Start

```sh
cd SOC-Labs/enterprise-soc-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1` (`admin` / `WAZUH_ADMIN_PASSWORD` from `.env`).
2. Under **Endpoints -> Deploy new agent**, enroll `wazuh-ent-target` using the generated registration password `WAZUH_REGISTRATION_PASSWORD` from `.env`, then start `/var/ossec/bin/wazuh-control start`.
3. Configure enterprise rules, `authd.pass`, mTLS certs, and target monitoring:
   ```sh
   bash scripts/configure-lab.sh
   ```
   Optional active response (`firewall-drop`, 300s on rule `100411`):
   ```sh
   WAZUH_ENT_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK bash scripts/configure-lab.sh --active-response
   ```
4. **Optional Cross-Platform Endpoints**:
   - **External Linux VM**: `sudo bash endpoints/linux/configure-linux-enterprise.sh`
   - **macOS (Docker host via `127.0.0.1`)**: `sudo bash endpoints/macos/configure-macos-enterprise.sh`
   - **Windows VM (set `WAZUH_AGENT_BIND_IP` in `.env` before `setup.sh`, supply `WAZUH_REGISTRATION_PASSWORD` during agent install)**: run elevated PowerShell `.\endpoints\windows\install-sysmon-enterprise.ps1` (supports optional `-ExpectedSysmonZipSha256` and `-ExpectedConfigSha256` flags for deterministic pinning)
5. Verify runtime segmentation, PKI, and container health with `bash scripts/healthcheck.sh`, run exercises per [exercises/README.md](exercises/README.md), and manage SHA-256 verified backups with `bash scripts/backup.sh` and `bash scripts/restore.sh <archive>`.

## Stop the Lab

```sh
bash scripts/down.sh
```
