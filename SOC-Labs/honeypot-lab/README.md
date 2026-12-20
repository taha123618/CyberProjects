# SSH/Telnet Honeypot (Cowrie) Lab

A standalone **Cowrie** honeypot lab under `SOC-Labs/honeypot-lab/`. Captures attacker interaction (commands, file downloads, sessions) as structured JSON for SOC triage, threat-intel enrichment (MISP), and case management (TheHive). Complements network sensors ([zeek-lab](../zeek-lab/README.md), [suricata-lab](../suricata-lab/README.md)) by providing host-level attacker telemetry.

## Objectives & Use Cases

- Deploy an SSH/Telnet honeypot with intentionally weak credentials to capture real attacker behavior.
- Collect structured JSON session logs (`cowrie.json`) for detection engineering and threat hunting.
- Enrich captured IPs/commands with MISP and open cases in TheHive.
- Practice safe handling of captured malware (downloads quarantined in a named volume).

## Architecture

```mermaid
flowchart LR
  A["Attacker<br/>(loopback client)"] -->|TCP 2222| E["honeypot-edge-proxy<br/>(nginx stream, loopback bind)"]
  E --> C["honeypot-cowrie<br/>(Cowrie SSH/Telnet)"]
  C --> L["cowrie-logs volume<br/>(cowrie.json)"]
  C --> D["cowrie-downloads volume<br/>(quarantined payloads)"]
```

Network planes: `honeypot-net` is `internal: true`; Cowrie itself has no published ports. The only host-facing hop is the nginx `stream` proxy on the masquerade-disabled `honeypot-edge` bridge, bound to `127.0.0.1:2222`. No outbound NAT is granted.

**Safety note:** this honeypot is intentionally weak and may attract real malware. Run only in an isolated lab. Never expose port 2222 to a public interface, and never execute downloaded payloads on the host.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2
- **Minimum**: 1 GB RAM, 1 CPU, 2 GB disk
- Free loopback port: `127.0.0.1:2222`

## Installation & Quick Start

```sh
cd SOC-Labs/honeypot-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

## Configuration

- `config/cowrie.cfg` — listener ports, hostname banner, output (JSON + text logs).
- `config/userdb.txt` — intentionally weak credential pairs captured on login.
- `config/edge-proxy.conf` — nginx stream proxy (loopback bind).

## Exercises & Expected Results

1. Connect to the honeypot:

   ```sh
   ssh -p 2222 root@127.0.0.1   # password: 123456 (or any in userdb.txt)
   ```

   Expected: a fake shell prompt; commands are logged.

2. Run a few commands inside the fake shell (`ls`, `wget http://example.com/x`, `cat /etc/passwd`), then exit.

3. Inspect captured sessions:

   ```sh
   docker compose exec cowrie cat /cowrie/cowrie-git/var/log/cowrie/cowrie.json | tail -20
   ```

   Expected: JSON events (`cowrie.session.connect`, `cowrie.login.success`, `cowrie.command.input`, `cowrie.session.closed`) with source IP, credentials, and commands.

4. Verify loopback-only binding:

   ```sh
   docker compose config --format json | python3 -c "import sys,json; d=json.load(sys.stdin); print([p for s in d['services'].values() for p in s.get('ports',[])])"
   ```

   Expected: `['127.0.0.1:2222:2222']` only.

## Troubleshooting

- **Connection refused on 2222**: container not up or edge-proxy not ready. `docker compose ps` and `docker compose logs edge-proxy`.
- **No JSON log file**: Cowrie writes on first session; trigger a login first.
- **Port 2222 already in use**: stop the other process or change `HONEYPOT_PORT` in `.env` and the compose port mapping.
- **Image pull fails**: check network; `docker compose pull`.

## Security Considerations

- Intentionally weak credentials and a fake shell — never deploy on a production or public network.
- Captured payloads are quarantined in a named volume; never execute them on the host.
- Loopback binding enforced; the edge bridge grants no outbound NAT.

## Resource Requirements

- **Minimum**: 1 GB RAM, 1 CPU, 2 GB disk
- **Recommended**: 2 GB RAM, 2 CPU, 5 GB disk

## Cleanup

```sh
bash scripts/down.sh          # stop containers
bash scripts/down.sh --clean  # also wipe volumes
```

## References & Further Learning

- [Cowrie Honeypot](https://github.com/cowrie/cowrie)
- [Cowrie Documentation](https://cowrie.readthedocs.io/)
- [MITRE ATT&CK](https://attack.mitre.org/)
