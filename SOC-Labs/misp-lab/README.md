# MISP Threat Intelligence Platform Lab

A standalone **MISP (Malware Information Sharing Platform)** threat intelligence, IOC lifecycle, and detection-feed export lab under `SOC-Labs/misp-lab/`.

## Objectives & Use Cases

- Deploy a pinned upstream `MISP/misp-docker` instance (`e440a17fd5f86a6cf6df51d06ce115a223fb40f0`) restricted strictly to `127.0.0.1:18543` with a freshly generated 4096-bit TLS certificate.
- Ingest structured IOC bundles (RFC 5737 IPs, `.invalid` domains, EICAR SHA-256) with TLP/MITRE ATT&CK taxonomy tags via REST API.
- Export threat-intelligence feeds into Wazuh CDB lists (`output/wazuh-misp.cdb`) and Suricata rules (`output/misp-suricata.rules`) to operationalize CTI across your SOC labs.

## Architecture

```mermaid
flowchart LR
  B["samples/lab-ioc-bundle.json"] --> P["scripts/ingest-and-export.py<br/>(TLS-Verified REST Client)"]
  P --> M["MISP Core + MariaDB + Redis<br/>(127.0.0.1:18543)"]
  P --> O1["output/wazuh-misp.cdb"]
  P --> O2["output/misp-suricata.rules"]
```

## Configuration

- `docker-compose.yml` / `docker-compose.override.yml` — MISP + MariaDB + Redis services, loopback bind on `127.0.0.1:18543`.
- `.env.example` — database passwords, MISP admin credentials, base URL.
- `scripts/setup.sh` — generates the 4096-bit TLS cert and rotates secrets.
- `scripts/export-to-wazuh.py` / `scripts/export-to-suricata.py` — IOC feed export helpers.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2, `git`, `openssl`, `python3`
- **Minimum**: 4 GB RAM, 2 CPU cores, 10 GB disk | **Recommended**: 6 GB RAM
- Free loopback ports: `127.0.0.1:18180`, `127.0.0.1:18543`

## Installation & Quick Start

```sh
cd SOC-Labs/misp-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1:18543` and log in as `admin@admin.test` using `MISP_ADMIN_PASSWORD` from `.env`.
2. Navigate to **Global Actions -> My Profile -> Auth keys**, create a new API key, and store it as `MISP_API_KEY` in `.env`.

## Exercises & Expected Results

1. **Automated IOC Ingestion & Feed Export**:

   ```sh
   MISP_API_KEY="$(grep '^MISP_API_KEY=' .env | cut -d= -f2-)" python3 scripts/ingest-and-export.py
   ```

   Expected result: Event created in MISP and detection feeds generated at `output/wazuh-misp.cdb` and `output/misp-suricata.rules`.
2. **Threat-Feed Integration**: Enable an open-source feed in MISP (**Sync Actions -> List Feeds**, e.g., CIRCL OSINT Feed), fetch attributes, and inspect correlation graphs.
3. **Ecosystem Integration**: Copy `output/misp-suricata.rules` into [suricata-lab](../suricata-lab/README.md) or connect MISP directly to [thehive-cortex-lab](../thehive-cortex-lab/README.md) and [soc-stack-lab](../soc-stack-lab/README.md).

## Security Considerations

- `misp/docker-compose.override.yml` uses `!override` to restrict ports strictly to `127.0.0.1`.
- Both `.env` and `vendor/misp-docker/.env` (plus `ssl/key.pem`) are set to mode `600`, and `ingest-and-export.py` verifies TLS against the generated `vendor/misp-docker/ssl/cert.pem`.

## Troubleshooting

- **Slow first boot**: MISP initializes MariaDB tables and taxonomies on first run (2–4 minutes). Follow progress with `cd vendor/misp-docker && docker compose logs -f misp-core`.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep MISP database
bash scripts/down.sh --clean  # Stop containers, remove volumes and exports
```

## References & Further Learning

- [MISP Project](https://www.misp-project.org/)
- [MISP Documentation](https://www.circl.lu/doc/misp/)
- [MISP Docker](https://github.com/MISP/misp-docker)
- [STIX/TAXII Documentation](https://oasis-open.github.io/cti-documentation/)
