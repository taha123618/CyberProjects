# Suricata Network IDS/IPS Lab

A standalone **Suricata (`8.0.1`)** Network Intrusion Detection and Prevention (NIDS/NIPS) lab under `SOC-Labs/suricata-lab/` with custom signatures, threshold tuning, EveBox alert triage, and an isolated live traffic generator that works identically on Linux and macOS Docker Desktop.

## Objectives & Use Cases

- Write and tune custom Suricata signatures (`SID 2000101`–`2000105`) for HTTP reconnaissance, path traversal, SQL injection, command injection, and C2 check-ins.
- Inspect rich JSON protocol metadata (`eve.json`: `alert`, `http`, `dns`, `tls`, `flow`) via CLI and EveBox.
- Learn IDS-to-IPS promotion workflows using [rules/ips-drop-example.rules](rules/ips-drop-example.rules) and rate limiting via [config/threshold.config](config/threshold.config).

## Architecture

```mermaid
flowchart LR
  T["suricata-lab-traffic<br/>(curl Attack Generator)"] -->|"Isolated Bridge (internal: true)"| V["suricata-lab-victim<br/>(Nginx 1.27)"]
  V ---|"Shared NetNS (eth0)"| S["suricata-lab-ids<br/>(Suricata 8.0.1)"]
  S -->|"logs/eve.json"| E["suricata-lab-evebox<br/>(127.0.0.1:15636)"]
```

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2, `python3`
- **Minimum**: 2 GB RAM, 2 CPU cores, 3 GB disk | **Recommended**: 4 GB RAM
- Free loopback ports: `127.0.0.1:15636` (EveBox), `127.0.0.1:18081` (Victim Nginx)

## Installation & Quick Start

```sh
cd SOC-Labs/suricata-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

## Exercises & Validation

1. Run the 5 controlled HTTP attack probes against `suricata-lab-victim`:
   ```sh
   SURICATA_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-attacks.sh --yes
   ```
2. Expected output: all 5 SIDs (`2000101`–`2000105`) appear in `logs/eve.json` and in EveBox at `http://127.0.0.1:15636`.
3. **Threshold Tuning**: Repeat the scanner probe (`2000101`) twice within 30 seconds and verify `config/threshold.config` suppresses duplicate alerts from the same source IP.
4. **IPS Promotion Exercise**: Review [rules/ips-drop-example.rules](rules/ips-drop-example.rules) to understand how validated `alert` rules transition to inline `drop` rules in NFQUEUE / AF_PACKET IPS deployments.
5. **SOC Ecosystem Integration**: Feed `logs/eve.json` into [elastic-security-lab](../elastic-security-lab/README.md), [Wazuh-labs](../Wazuh-labs/README.md), or [soc-stack-lab](../soc-stack-lab/README.md).

## Security Considerations

- `suricata-lab-net` is `internal: true`, host bindings are restricted to `127.0.0.1`, and `suricata-lab-traffic` drops all Linux capabilities (`cap_drop: ALL`).
- EveBox runs with `--no-auth` solely because it is bound exclusively to `127.0.0.1:15636` for local lab triage; never expose it on `0.0.0.0`.

## Troubleshooting

- **EveBox shows no events**: Run `simulate-attacks.sh` first, then restart `evebox` (`docker compose restart evebox`) so oneshot re-indexes `logs/eve.json`.
- **Suricata fails to bind `eth0`**: Ensure `victim-web` is running (`docker compose ps`).

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep logs
bash scripts/down.sh --clean  # Stop containers, remove volumes and eve.json
```
