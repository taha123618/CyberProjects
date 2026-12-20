# Wazuh Labs

Three progressive, isolated Wazuh `v4.14.7` Docker labs under `SOC-Labs/Wazuh-labs/`. Each lab runs Wazuh Indexer, Wazuh Manager, and Wazuh Dashboard bound strictly to `127.0.0.1` alongside containerized Ubuntu `22.04` endpoints and sensors.

> All three labs share upstream `wazuh-docker` (`single-node`) host ports (`443`, `1514`, `1515`, `9200`, `55000`) and external network `single-node_default`. Stop the running lab with `bash scripts/down.sh` (or `bash scripts/down.sh --clean` to remove volumes) before starting another; `up.sh` also checks a per-lab `.soc-lab-stamp` and automatically resets stale cross-lab `single-node_*` volumes on switch.

## Learning Path

| Tier | Lab | Focus | Containers Added | Guide |
|---|---|---|---|---|
| 1 · Beginner | **[beginner-lab](beginner-lab/README.md)** | Single-node SIEM basics, `/etc` real-time FIM, SSH brute force, and Suricata `eve.json` alerts | `wazuh-lab-target` (`sshd`, `rsyslogd`, Suricata, Wazuh agent) | [beginner-lab/README.md](beginner-lab/README.md) |
| 2 · Intermediate | **[intermediate-lab](intermediate-lab/README.md)** | Multi-endpoint correlation, custom rules (`100200`–`100243`), CDB IP lists, Nginx probes, plus optional Windows (Sysmon) & macOS targets | `wazuh-interm-web` (`nginx`), `wazuh-interm-sensor` (`suricata`), optional Win/macOS agents | [intermediate-lab/README.md](intermediate-lab/README.md) |
| 3 · Advanced | **[advanced-lab](advanced-lab/README.md)** | SHA-256/IP IOC CDB matching, frequency rules (`100300`–`100343`), isolated Python SOAR webhook (`adv-soar-internal`), active response, plus optional Windows (Sysmon/LOLBins) & macOS tracks | `wazuh-adv-target` (`nginx`, `suricata`, `iptables`), `wazuh-adv-soar` (non-root, internal-only SOAR), `wazuh-adv-redteam`, optional Win/macOS agents | [advanced-lab/README.md](advanced-lab/README.md) |

## Progression Architecture

```mermaid
flowchart LR
  B["1. Beginner<br/>beginner-lab<br/>(1 Target + FIM + SSH + Suricata)"] --> I["2. Intermediate<br/>intermediate-lab<br/>(2 Targets + Nginx + Custom Rules + CDB IPs)"]
  I --> A["3. Advanced<br/>advanced-lab<br/>(Hash IOCs + Frequency Rules + Isolated SOAR + Active Response)"]
  A --> S["4. Full SOC Stack<br/>../soc-stack-lab<br/>(Elastic + TheHive + MISP + Velociraptor)"]
  S --> E["5. Enterprise Hardened<br/>../enterprise-soc-lab<br/>(mTLS SOAR + authd + auditd + Cross-Platform)"]
```

## Requirements

- Docker Engine or Docker Desktop (`6 GB+` RAM, Docker Compose v2)
- `git`, `openssl`, `python3`
- Linux host: `setup.sh` sets `vm.max_map_count=262144` (requires `sudo`)

## Common Workflow

Inside any tier (`SOC-Labs/Wazuh-labs/<tier>`):

```sh
cd SOC-Labs/Wazuh-labs/beginner-lab   # or intermediate-lab / advanced-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1` (`admin` / `WAZUH_ADMIN_PASSWORD` from `.env`).
2. Enroll the target container(s) under **Endpoints -> Deploy new agent** (`DEB amd64` or `arm64`, server `wazuh.manager`) and start `/var/ossec/bin/wazuh-control start`.
3. Configure monitoring/rules and run the tier's exercises:
   - **Beginner**: `bash scripts/configure-target-agent.sh` -> [lab-target/README.md](beginner-lab/lab-target/README.md)
   - **Intermediate**: `bash scripts/configure-lab.sh` -> [intermediate-lab/exercises/README.md](intermediate-lab/exercises/README.md)
   - **Advanced**: `bash scripts/configure-lab.sh` (or `--active-response`) -> [advanced-lab/exercises/README.md](advanced-lab/exercises/README.md)
4. Tear down when finished or switching tiers:

   ```sh
   bash scripts/down.sh          # stop containers, keep volumes
   bash scripts/down.sh --clean  # stop containers and remove volumes
   ```

## Troubleshooting Checklist

- **Port already in use**: stop the other Wazuh tier with `bash scripts/down.sh`.
- **Dashboard not loading**: wait 2–3 minutes, then check `docker compose ps`.
- **Indexer exits**: confirm `vm.max_map_count` is at least `262144`.
- **Agent not enrolling**: confirm the target can reach `wazuh.manager` on the lab network.
- **Stale volumes after switching tiers**: run `bash scripts/down.sh --clean` once.

## References & Further Learning

- [Wazuh Documentation](https://documentation.wazuh.com/current/index.html)
- [Wazuh Docker Deployment](https://documentation.wazuh.com/current/deployment-options/docker/index.html)
- [Wazuh Rules Syntax](https://documentation.wazuh.com/current/user-manual/ruleset/ruleset-xml-syntax/rules.html)
- [MITRE ATT&CK Framework](https://attack.mitre.org/)
