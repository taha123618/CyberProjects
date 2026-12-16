# Centralized Loopback Port Registry

All published host ports across `SOC-Labs/` and `Penetration-Testing-Labs/` bind strictly to `127.0.0.1`. Automated verification runs via `python3 scripts/check-ports-and-pinning.py` (`make check-ports`) and GitHub Actions CI.

## Standalone `SOC-Labs/` Ports (Non-Overlapping)

| Port (`127.0.0.1`) | Protocol | Lab | Service |
|---|---|---|---|
| `2222` | TCP | `SOC-Labs/honeypot-lab` | Cowrie SSH honeypot (via loopback edge proxy) |
| `12201` | TCP/UDP | `SOC-Labs/opensearch-graylog-lab` | Graylog GELF structured log input |
| `15140` | UDP | `SOC-Labs/opensearch-graylog-lab` | Graylog Syslog input |
| `15601` | TCP | `SOC-Labs/elastic-security-lab` | Kibana / Elastic Security UI |
| `15602` | TCP | `SOC-Labs/ad-telemetry-lab` | OpenSearch Dashboards (AD & Sysmon telemetry) |
| `15636` | TCP | `SOC-Labs/suricata-lab` | EveBox alert triage UI |
| `15678` | TCP | `SOC-Labs/soar-automation-lab` | n8n SOAR UI & Alert Webhooks |
| `15985` | TCP | `SOC-Labs/ad-telemetry-lab` | Fluent Bit HTTP Windows/Sysmon telemetry receiver |
| `18000` | TCP | `SOC-Labs/velociraptor-lab` | Velociraptor client frontend |
| `18081` | TCP | `SOC-Labs/suricata-lab` | Suricata victim web target |
| `18082` | TCP | `SOC-Labs/zeek-lab` | Zeek victim web target |
| `18083` | TCP | `SOC-Labs/security-onion-lab` | Companion NSM target web |
| `18084` | TCP | `SOC-Labs/ossim-lab` | Companion OSSIM target web |
| `18180` | TCP | `SOC-Labs/misp-lab` | MISP HTTP redirect |
| `18543` | TCP | `SOC-Labs/misp-lab` | MISP HTTPS UI / API |
| `18889` | TCP | `SOC-Labs/velociraptor-lab` | Velociraptor admin GUI |
| `19000` | TCP | `SOC-Labs/thehive-cortex-lab` | TheHive 5 UI (shared only with `soc-stack-lab/thehive`) |
| `19001` | TCP | `SOC-Labs/thehive-cortex-lab` | Cortex 3 UI / API |
| `19002` | TCP | `SOC-Labs/opensearch-graylog-lab` | Graylog Web UI & REST API |
| `19200` | TCP | `SOC-Labs/elastic-security-lab` | Elasticsearch REST API |
| `19202` | TCP | `SOC-Labs/ad-telemetry-lab` | OpenSearch AD Telemetry REST API |

> Labs with **no host ports**: `sigma-yara-hunting-lab`, `memory-forensics-lab`, `timeline-forensics-lab`.

## Mutually Exclusive Wazuh & Unified SOC Stack Ports

Run only one Wazuh-based stack at a time (`bash scripts/down.sh --clean` before switching):

| Port (`127.0.0.1`) | Labs Sharing Port | Service |
|---|---|---|
| `443`, `1514`, `1515`, `9200`, `55000` | `Wazuh-labs/{beginner,intermediate,advanced}-lab`, `enterprise-soc-lab`, `soc-stack-lab/wazuh` | Wazuh Dashboard, Agent ingestion/enrollment, Indexer, Manager API |
| `5601`, `9201` | `soc-stack-lab/elastic` | Kibana & Elasticsearch (SOC) |
| `8080`, `8443` | `soc-stack-lab/misp` | MISP HTTP/HTTPS |
| `8889` | `soc-stack-lab/velociraptor` | Velociraptor GUI (`${DOCKER_HOST_IP}:8000` for LAN clients) |
| `19000` | `soc-stack-lab/thehive` | TheHive 5 (do not run simultaneously with `thehive-cortex-lab`) |

## `Penetration-Testing-Labs/` Ports (Non-Overlapping)

| Port (`127.0.0.1`) | Protocol | Lab | Service |
|---|---|---|---|
| `3000` | TCP | `Penetration-Testing-Labs/web-app-security` | OWASP Juice Shop |
| `5001` | TCP | `Penetration-Testing-Labs/web-app-security` | Synthetic SQLi Flask target |
| `14566` | TCP | `Penetration-Testing-Labs/cloud-container-security` | Opt-in LocalStack AWS emulator (`localstack/compose.localstack.yml`) |
| `15353` | TCP/UDP | `Penetration-Testing-Labs/reconnaissance-osint` | CoreDNS (`lab.test`) |
| `18080` | TCP | `Penetration-Testing-Labs/reconnaissance-osint` | Recon Nginx target |
| `18090` | TCP | `Penetration-Testing-Labs/api-microservices-security` | REST & GraphQL Flask fixture |
| `18092` | TCP | `Penetration-Testing-Labs/cloud-container-security` | Unprivileged hardened Nginx fixture |
| `18093` | TCP | `Penetration-Testing-Labs/digital-forensics-incident-response` | DFIR evidence target |
| `18094` | TCP | `Penetration-Testing-Labs/infrastructure-security` | DVWA posture fixture |
| `18095` | TCP | `Penetration-Testing-Labs/vulnerability-reporting` | Local header-review target |
| `18443` | TCP | `Penetration-Testing-Labs/network-assessment` | Network scan target |

> Labs with **no host ports**: `password-security` (internal container only), `active-directory` (Vagrant host-only `192.168.56.0/24`), `wireless-security` (isolated Wi-Fi adapter).

## `Penetration-Testing-Labs/` Multi-Service Range Ports (Non-Overlapping)

| Port (`127.0.0.1`) | Protocol | Range | Service |
|---|---|---|---|
| `23000` | TCP | `Penetration-Testing-Labs/web-api-range` | OWASP Juice Shop |
| `24566` | TCP | `Penetration-Testing-Labs/cloud-container-range` | LocalStack AWS IAM/S3/STS Emulator |
| `28080` | TCP | `Penetration-Testing-Labs/web-api-range` | OWASP WebGoat |
| `28081` | TCP | `Penetration-Testing-Labs/web-api-range` | DVWA |
| `28082` | TCP | `Penetration-Testing-Labs/network-pivoting-range` | DMZ Gateway HTTP entry (internal `corp` & `vault` have zero host ports) |
| `28092` | TCP | `Penetration-Testing-Labs/cloud-container-range` | Hardened unprivileged Nginx container audit target |
| `28389` | TCP | `Penetration-Testing-Labs/ad-attack-path-lab` | Synthetic OpenLDAP directory (`dc=corp,dc=lab`) |
| `28443` | TCP | `Penetration-Testing-Labs/attacker-workstation` | Benign Purple-Team ATT&CK telemetry beacon sandbox |
