# TheHive 5 & Cortex 3 Incident Management & Orchestration Lab

A standalone **TheHive (`5.8`) + Cortex (`3.1.8`)** Security Incident Response Platform (SIRP) and automated observable-analysis lab under `SOC-Labs/thehive-cortex-lab/`.

## Objectives & Use Cases

- Deploy TheHive 5 backed by Cassandra `4.1` and Elasticsearch `8.19.0`, paired with Cortex 3 on an isolated internal Docker bridge (`ir-net`, `internal: true`).
- Manage alerts, promote alerts into structured investigation cases, assign tasks, track observables/IOCs, and connect Cortex analyzers/responders.
- Practice REST API alert ingestion using [scripts/create-sample-alert.py](scripts/create-sample-alert.py).

## Architecture

```mermaid
flowchart LR
  A["create-sample-alert.py<br/>(or Wazuh / Elastic Alert)"] --> TH["thc-thehive<br/>(127.0.0.1:19000)"]
  TH <--> C["thc-cortex<br/>(127.0.0.1:19001)"]
  TH --> CAS["thc-cassandra (4.1)"]
  TH --> ES["thc-elasticsearch (8.19.0)"]
  C --> ES
```

Network planes: `ir-net` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so TheHive and Cortex are also on `ir-net-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; Cassandra and Elasticsearch stay only on `ir-net`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2, `openssl`, `python3`
- **Minimum**: 6 GB RAM, 4 CPU cores, 15 GB disk | **Recommended**: 8 GB RAM
- Free loopback ports: `127.0.0.1:19000` (TheHive), `127.0.0.1:19001` (Cortex)
- **CPU architecture**: Cortex `3.1.8-1` is published only for `linux/amd64`. On Apple Silicon / other `arm64` hosts Docker must emulate it; first startup can take several minutes and may exceed a short boot timeout. An `x86_64` host or VM is strongly recommended. The Compose file pins `platform: linux/amd64` so the intent is explicit.

## Installation & Quick Start

```sh
cd SOC-Labs/thehive-cortex-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. **Initialize Cortex (`http://127.0.0.1:19001`)**: Create the super-admin account, create an organisation (`SOCLab`), create an org-admin user, generate a Cortex API key (`CORTEX_API_KEY`), and put it in `.env`.
2. **Initialize TheHive (`http://127.0.0.1:19000`)**: Log in with vendor initial admin credentials (rotate immediately), create organisation `SOCLab` + an analyst account + API key (`THEHIVE_API_KEY`), and add it to `.env`.
3. Restart `thehive` (`docker compose restart thehive`) so it picks up `CORTEX_API_KEY` from `.env` (or configure Cortex directly in TheHive **Platform Management -> Connectors -> Cortex**).

## Configuration

- `docker-compose.yml` — lab services on an isolated `internal: true` network; host ports bound to `127.0.0.1` only.
- `config/`, `scripts/`, `templates/` (where present) — detection rules, proxy configs, and helpers.
- `.env.example` — copy to `.env` before `up.sh`.

## Exercises & Expected Results

1. **Automated Alert Ingestion**:

   ```sh
   THEHIVE_API_KEY="$(grep '^THEHIVE_API_KEY=' .env | cut -d= -f2-)" python3 scripts/create-sample-alert.py
   ```

   Expected result: Alert `Suspicious Outbound C2 Connection & Malicious Hash Drop` appears in TheHive with 3 tagged observables (`198.51.100.42`, `c2-lab.example.invalid`, EICAR SHA-256).
2. **Case Orchestration**: Import the alert into a new Case, add investigation tasks (`Triage`, `Containment`, `Eradication`, `Lessons Learned`), and run enabled Cortex analyzers against observables.
3. **Ecosystem Integration**: Connect [misp-lab](../misp-lab/README.md) as a TheHive threat-intel connector and feed alerts from [Wazuh-labs](../Wazuh-labs/README.md) or [soc-stack-lab](../soc-stack-lab/README.md).

## Security Considerations

- All services run on `ir-net` (`internal: true`) with host ports bound strictly to `127.0.0.1`.
- Cortex runs with `job.runner = [process]` (avoiding mounting `/var/run/docker.sock` into the Cortex container).

## Troubleshooting

- **TheHive takes 2–3 minutes on first start**: Wait for `thc-cassandra` and `thc-elasticsearch` healthchecks to become `healthy` (`docker compose ps`).
- **Community license prompt**: StrangeBee offers a free Community license for homelab use; follow the in-app banner if requested.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep Cassandra/ES volumes
bash scripts/down.sh --clean  # Stop containers and remove all volumes
```

## References & Further Learning

- [TheHive Documentation](https://docs.strangebee.com/thehive/)
- [Cortex Documentation](https://docs.strangebee.com/cortex/)
- [MITRE ATT&CK](https://attack.mitre.org/)
