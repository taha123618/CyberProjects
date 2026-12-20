# Suricata Network IDS/IPS Lab

A standalone **Suricata (`8.0.1`)** Network Intrusion Detection and Prevention (NIDS/NIPS) lab under `SOC-Labs/suricata-lab/` with custom signatures, threshold tuning, EveBox alert triage, and an isolated live traffic generator that works identically on Linux and macOS Docker Desktop.

## Objectives & Use Cases

- Write and tune custom Suricata signatures (`SID 2000101`–`2000105`) for HTTP reconnaissance, path traversal, SQL injection, command injection, and C2 check-ins.
- Inspect rich JSON protocol metadata (`eve.json`: `alert`, `http`, `dns`, `tls`, `flow`) via CLI and EveBox.
- Learn IDS-to-IPS promotion workflows using [rules/ips-drop-example.rules](rules/ips-drop-example.rules) and rate limiting via [config/threshold.config](config/threshold.config).

## Architecture

```mermaid
flowchart LR
  T["suricata-lab-traffic<br/>(curl Attack Generator)"] -->|"suricata-lab-net (internal: true)"| V["suricata-lab-victim<br/>(Nginx 1.27)"]
  V ---|"Shared NetNS (eth0)"| S["suricata-lab-ids<br/>(Suricata 8.0.1)"]
  S -->|"logs/eve.json"| E["suricata-lab-evebox<br/>(127.0.0.1:15636)"]
  H["Analyst host"] -->|"127.0.0.1:18081"| P["suricata-lab-edge-proxy<br/>(nginx stream)"]
  P -->|"victim-web:80"| V
  H -->|"127.0.0.1:15636"| E
```

Two networks are used deliberately. `suricata-lab-net` is `internal: true` and carries all attack traffic and the IDS. Docker cannot publish ports for a container that is only on an internal network, so the browser-facing victim is reached through a one-hop nginx stream proxy on a second, non-internal bridge (`suricata-lab-edge`) whose IP masquerading is disabled. The victim itself never leaves the internal network, so the traffic Suricata inspects is unaffected by the proxy. EveBox is published the same way, from the edge network only.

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

2. Expected output: all 5 SIDs (`2000101`–`2000105`) appear in `logs/eve.json`. EveBox imports the log at container start, so restart it to review the new alerts at `http://127.0.0.1:15636`:

   ```sh
   docker compose restart evebox
   ```

3. **Threshold Tuning**: Repeat the scanner probe (`2000101`) twice within 30 seconds and verify `config/threshold.config` suppresses duplicate alerts from the same source IP.
4. **IPS Promotion Exercise**: Review [rules/ips-drop-example.rules](rules/ips-drop-example.rules) to understand how validated `alert` rules transition to inline `drop` rules in NFQUEUE / AF_PACKET IPS deployments.
5. **SOC Ecosystem Integration**: Feed `logs/eve.json` into [elastic-security-lab](../elastic-security-lab/README.md), [Wazuh-labs](../Wazuh-labs/README.md), or [soc-stack-lab](../soc-stack-lab/README.md).

## Expected Results

- `logs/eve.json` contains one `alert` record per probe, carrying SIDs `2000101`–`2000105` with `event_type: alert`, the correct `signature`, and `src_ip` of the traffic-generator container.
- After `docker compose restart evebox`, EveBox at `http://127.0.0.1:15636` lists the same five signatures. `curl -s http://127.0.0.1:15636/api/alerts` returns five events whose `_source.alert.signature_id` values are `2000101`–`2000105`.
- The repeated scanner probe produces **one** alert within the threshold window rather than two, confirming `config/threshold.config` suppression.
- `logs/suricata.log` reports the ruleset loaded without syntax errors and shows the engine running in IDS (`alert`) mode on the victim's shared network namespace.

## Security Considerations

- `suricata-lab-net` is `internal: true` and carries all attack traffic; `suricata-lab-traffic` drops all Linux capabilities (`cap_drop: ALL`).
- The only host bindings are `127.0.0.1:18081` (edge proxy) and `127.0.0.1:15636` (EveBox). The `suricata-lab-edge` bridge exists solely to make those two bindings possible and has IP masquerading disabled; the victim and the IDS never join it.
- EveBox runs with `--no-auth` solely because it is bound exclusively to `127.0.0.1:15636` for local lab triage; never expose it on `0.0.0.0`.

## Troubleshooting

- **EveBox shows no events**: Run `simulate-attacks.sh` first, then restart `evebox` (`docker compose restart evebox`) so oneshot re-indexes `logs/eve.json`.
- **Suricata fails to bind `eth0`**: Ensure `victim-web` is running (`docker compose ps`).
- **A published UI is unreachable and `docker port` prints nothing**: on current Docker Engine a container attached only to an `internal: true` network cannot have ports published, and the mapping is dropped silently. That is why `victim-web` sits behind `suricata-lab-edge-proxy` and `evebox` joins `suricata-lab-edge`. Do not move the victim onto the edge network to "fix" it — that would put attack traffic outside the internal plane.
- **Custom rule fails to load with `bad option value formatting`**: Suricata splits rule options on `;`, including inside `pcre`. Write `\x3b` instead of a literal semicolon in the pattern (the command-injection rule does this). Check the loaded count in `docker logs suricata-lab-ids` — a single failed rule is easy to miss.
- **Path traversal probe never alerts**: match on `http.uri.raw`. Suricata normalizes `http.uri`, which removes `../`, so a `content:"../"` rule on the normalized buffer cannot match.
- **`evebox` exits with an unknown-option error after editing the command**: EveBox `0.32.0` removed the old `oneshot --port/--no-auth` flags. `oneshot` binds `5636` (the compose mapping targets it) and serves without authentication, which is acceptable only because it is published on `127.0.0.1`.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep logs
bash scripts/down.sh --clean  # Stop containers, remove volumes and eve.json
```

## References & Further Learning

- [Suricata Documentation](https://docs.suricata.io/)
- [Suricata Rule Writing](https://docs.suricata.io/en/latest/rules/index.html)
- [EveBox Documentation](https://evebox.readthedocs.io/)
- [Emerging Threats Open Rules](https://rules.emergingthreats.net/)
