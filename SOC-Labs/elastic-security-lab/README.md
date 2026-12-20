# Elastic Security Standalone SIEM Lab

A lightweight, self-contained **Elastic Security (`8.19.0`)** SIEM and threat-hunting lab under `SOC-Labs/elastic-security-lab/`. Built for focused detection engineering, ECS log ingestion, KQL hunting, and alert triage without requiring the 32 GB full multi-tool stack in [soc-stack-lab](../soc-stack-lab/README.md).

## Objectives & Use Cases

- Deploy an authenticated single-node Elasticsearch + Kibana + Filebeat telemetry pipeline on an isolated internal Docker bridge (`elastic-siem-net`, `internal: true`).
- Ship Elastic Common Schema (ECS) endpoint logs via Filebeat into `logs-lab.endpoint-*`.
- Load KQL and threshold detection rules (`T1110`, `T1059.001`, `T1053.003`) via the Kibana Detection Engine API.
- Practice KQL threat hunting, alert triage, timeline investigation, and rule tuning.

## Architecture

```mermaid
flowchart LR
  S["simulate-telemetry.sh<br/>(ECS NDJSON Events)"] --> F["es-lab-filebeat<br/>(Filebeat 8.19.0)"]
  F --> E["es-lab-elasticsearch<br/>(127.0.0.1:19200)"]
  E <--> K["es-lab-kibana<br/>(Elastic Security 127.0.0.1:15601)"]
  R["load-rules.sh<br/>(Detection Rules API)"] --> K
```

Network planes: `elastic-siem-net` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so Elasticsearch and Kibana are also on `elastic-siem-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; Filebeat and the password-setup job stay only on `elastic-siem-net`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Configuration

- `docker-compose.yml` — lab services on an isolated `internal: true` network; host ports bound to `127.0.0.1` only.
- `config/`, `scripts/`, `templates/` (where present) — detection rules, proxy configs, and helpers.
- `.env.example` — copy to `.env` before `up.sh`.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2, `openssl`, `python3`
- **Minimum**: 4 GB RAM, 2 CPU cores, 15 GB disk | **Recommended**: 6–8 GB RAM, 4 CPU cores
- Free loopback ports: `127.0.0.1:19200` (Elasticsearch), `127.0.0.1:15601` (Kibana)
- Linux hosts: set `sudo sysctl -w vm.max_map_count=262144`

## Installation & Quick Start

```sh
cd SOC-Labs/elastic-security-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open Kibana at `http://127.0.0.1:15601` and log in as `elastic` using `ELASTIC_PASSWORD` from `.env`.
2. Load the three custom Elastic Security detection rules ([rules/detection-rules.json](rules/detection-rules.json)):

   ```sh
   bash scripts/load-rules.sh
   ```

3. Generate realistic ECS authentication, encoded PowerShell, and cron persistence telemetry:

   ```sh
   ELASTIC_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-telemetry.sh --yes
   ```

## Investigation & Threat Hunting Exercises

1. **Discover & KQL Hunting**: Open **Analytics -> Discover**, create data view `logs-lab.endpoint-*`, and run:
   - SSH brute force: `event.category: "authentication" and event.outcome: "failure"`
   - Encoded PowerShell: `process.name: "powershell.exe" and process.command_line: *EncodedCommand*`
   - Persistence drops: `file.path: /etc/cron.d/*`
2. **Detection Alerts & Timelines**: Open **Security -> Alerts** and wait 1–2 minutes for rule intervals to fire:
   - `Lab - SSH Authentication Brute Force Burst` (threshold `>= 5` on `198.51.100.25`)
   - `Lab - Encoded PowerShell Execution` (high severity, `T1059.001`)
   - `Lab - Suspicious Cron Persistence File Creation` (high severity, `T1053.003`)
3. **Ecosystem Integration**: Connect this Elastic SIEM pattern with [suricata-lab](../suricata-lab/README.md) (`eve.json`) or upgrade to the unified six-tool stack in [soc-stack-lab](../soc-stack-lab/README.md).

## Expected Results

After `simulate-telemetry.sh` completes and the rule intervals elapse:

- **Ingestion**: `Discover` on `logs-lab.endpoint-*` shows the simulated ECS documents (8 events for the default run), each with `host.name`, `event.category`, and `process.command_line` populated.
- **Detection**: `Security -> Alerts` contains one alert each for `Lab - SSH Authentication Brute Force Burst` (threshold `>= 5` from `198.51.100.25`), `Lab - Encoded PowerShell Execution`, and `Lab - Suspicious Cron Persistence File Creation`.
- **Hunting**: the three KQL queries in step 1 each return the matching subset, and a Timeline built from an alert shows the surrounding authentication or process events for the same host.
- **Rules**: all three rules are listed as enabled under **Security -> Rules -> Detection rules** with `T1110`, `T1059.001`, and `T1053.003` mapped.

## Security Considerations

- All host ports bind strictly to `127.0.0.1` (`19200`, `15601`), and `elastic-siem-net` is `internal: true`.
- `setup.sh` generates unique high-entropy passwords into gitignored `.env` (`chmod 600`); `kibana-password-setup` passes credentials via `curl -K -` / stdin rather than CLI arguments.

## Troubleshooting

- **Elasticsearch exits with `max virtual memory areas` on Linux**: Run `sudo sysctl -w vm.max_map_count=262144` and re-run `bash scripts/up.sh`.
- **Kibana still initializing**: Wait 60–90 seconds after `up.sh` and check `docker compose logs --tail 30 kibana`.
- **No alerts in Security -> Alerts**: Confirm `es-lab-filebeat` shipped events (`Discover` shows 8 docs) and rules are enabled under **Security -> Rules -> Detection rules**.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep Elasticsearch volume
bash scripts/down.sh --clean  # Stop containers, delete volumes and simulated logs
```

## References & Further Learning

- [Elastic Security Documentation](https://www.elastic.co/docs/solutions/security)
- [Elastic Common Schema (ECS)](https://www.elastic.co/docs/reference/ecs)
- [Elastic Detection Rules](https://github.com/elastic/detection-rules)
