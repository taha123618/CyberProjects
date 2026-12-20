# Zeek Network Security Monitoring & Protocol Analysis Lab

A standalone **Zeek (`7.0.4`)** network traffic analysis and behavioral detection lab under `SOC-Labs/zeek-lab/`. Complements signature-based IDS ([suricata-lab](../suricata-lab/README.md)) with rich protocol metadata (`conn.log`, `http.log`, `dns.log`, `ssl.log`) and programmable behavioral notices (`notice.log`).

## Objectives & Use Cases

- Extract structured JSON protocol metadata from live container traffic (`LogAscii::use_json=T`).
- Author custom Zeek detection scripts ([zeek-scripts/lab-detections.zeek](zeek-scripts/lab-detections.zeek)) covering cleartext HTTP Basic Auth, scanner User-Agents, HTTP C2 beacon URIs, and long DNS tunnel queries.
- Perform automated behavioral threat hunting over Zeek JSON logs using [scripts/hunt-zeek-logs.py](scripts/hunt-zeek-logs.py).

## Architecture

```mermaid
flowchart LR
  T["zeek-lab-traffic<br/>(Traffic Generator)"] -->|"Isolated Bridge (internal: true)"| V["zeek-lab-victim<br/>(Nginx 1.27)"]
  V ---|"Shared NetNS (eth0)"| Z["zeek-lab-sensor<br/>(Zeek 7.0.4 + lab-detections.zeek)"]
  Z -->|"JSON logs/"| H["scripts/hunt-zeek-logs.py<br/>(conn / http / notice)"]
```

Network planes: `zeek-lab-net` is `internal: true` (no route off the host), and the victim's only NIC stays on it, so the Zeek sensor's `eth0` capture (shared network namespace) still sees the real attack traffic. Docker cannot publish ports for a container that is solely on an internal network, so the victim itself carries no `ports:`; a small nginx `stream` proxy (`zeek-lab-edge-proxy`, on both `zeek-lab-net` and the masquerade-disabled `zeek-lab-edge` bridge) provides the single host-facing hop to `victim-web:80`. The proxy forwards plain TCP without rewriting, the edge grants no outbound NAT, and the host binding stays `127.0.0.1:18082`-only.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2, `python3`
- **Minimum**: 2 GB RAM, 2 CPU cores, 2 GB disk
- Free loopback port: `127.0.0.1:18082`

## Installation & Quick Start

```sh
cd SOC-Labs/zeek-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

## Configuration

- `docker-compose.yml` — lab services on an isolated `internal: true` network; host ports bound to `127.0.0.1` only.
- `config/`, `scripts/`, `templates/` (where present) — detection rules, proxy configs, and helpers.
- `.env.example` — copy to `.env` before `up.sh`.

## Exercises & Expected Results

1. Generate behavioral anomalies on the isolated bridge:

   ```sh
   ZEEK_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-traffic.sh --yes
   ```

2. Expected notices in `logs/notice.log`:
   - `LabDetections::Cleartext_HTTP_Basic_Auth`
   - `LabDetections::Suspicious_Scanner_User_Agent`
   - `LabDetections::Possible_HTTP_Beacon_URI`
3. Inspect raw protocol logs (`logs/conn.log`, `logs/http.log`) or re-run the hunter:

   ```sh
   python3 scripts/hunt-zeek-logs.py logs
   ```

4. **Ecosystem Integration**: Ship Zeek JSON logs into [elastic-security-lab](../elastic-security-lab/README.md) via Filebeat or run Zeek alongside Suricata inside [security-onion-lab](../security-onion-lab/README.md).

## Security Considerations

- All traffic stays inside `zeek-lab-net` (`internal: true`), `zeek-lab-traffic` drops all Linux capabilities, and the HTTP Basic Auth probe uses a synthetic dummy credential only.

## Troubleshooting

- **No `.log` files appear**: Wait 3–5 seconds after `up.sh` for Zeek to initialize `eth0`, then verify `docker logs zeek-lab-sensor`.
- **Checksum offload warnings**: Zeek is launched with `-C` to ignore virtual-NIC checksum offloading inside containers.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep logs
bash scripts/down.sh --clean  # Stop containers and remove generated JSON logs
```

## References & Further Learning

- [Zeek Documentation](https://docs.zeek.org/)
- [Zeek Script Reference](https://docs.zeek.org/en/master/script-reference/scripts.html)
- [MITRE ATT&CK](https://attack.mitre.org/)
