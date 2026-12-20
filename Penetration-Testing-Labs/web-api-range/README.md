# Web & API Security Training Range (OWASP Juice Shop, DVWA, WebGoat & crAPI)

> **Authorized Local Use Only:** All intentionally vulnerable applications bind strictly to `127.0.0.1` on an edge bridge with `enable_ip_masquerade: false`. Never expose these containers to a LAN or public interface.

## Purpose and Learning Objectives

Consolidates official open-source OWASP web and API training platforms into a single isolated loopback range, paired with `Penetration-Testing-Labs/api-microservices-security` for REST/GraphQL/JWT exercises and `SOC-Labs/suricata-lab` for blue-team detection validation.

- Practice OWASP Top 10 and OWASP API Top 10 vulnerability assessment against legitimate training targets.
- Correlate web application probes and injection patterns with Suricata IDS (`SID 2000101-2000105`) and Elastic Security KQL hunts.
- Document root-cause remediation (parameterized queries, strict authorization checks, CSRF tokens, SSRF allowlists).

## Architecture

```mermaid
flowchart LR
  USER["Browser / Local Proxy (127.0.0.1)"] -->|"Loopback Only"| EDGE["web_edge (no IP masquerade)"]
  EDGE --> JS["OWASP Juice Shop (:23000)"]
  EDGE --> DVWA["DVWA (:28081)"]
  EDGE --> WG["OWASP WebGoat (:28080)"]
  JS --- INT["web_internal (internal: true)"]
  DVWA --- INT
  WG --- INT
```

## Prerequisites and Hardware Sizing

- **Minimum:** 2 CPU cores, 3 GB RAM, 4 GB disk, Docker Compose v2.
- **Recommended:** 4 CPU cores, 4 GB RAM.

## Port Map and Credentials

| Service | Host Binding | Container Port | Notes |
| --- | --- | --- | --- |
| OWASP Juice Shop | `127.0.0.1:23000` | `3000/tcp` | Modern SPA & REST/JWT OWASP Top 10 target |
| DVWA | `127.0.0.1:28081` | `80/tcp` | Classic PHP/MySQL web security target |
| OWASP WebGoat | `127.0.0.1:28080` | `8080/tcp` | Guided OWASP lessons including JWT, SSRF, and injection |

| Application | Training Login | Notes |
| --- | --- | --- |
| DVWA | Default upstream training account (`admin` / `password`) | Localhost only; click **Create / Reset Database** on first visit |
| OWASP Juice Shop & WebGoat | Register a local training user in browser | Stored in local ephemeral/named volumes |

## Quick Start

```sh
cd Penetration-Testing-Labs/web-api-range
make setup
make up
make test
```

For OWASP crAPI (multi-service microservices range) and GraphQL/JWT exercises, also pair with:

- Official OWASP crAPI deployment guide (`https://github.com/OWASP/crAPI`) configured with `127.0.0.1:28888` loopback override.
- `Penetration-Testing-Labs/api-microservices-security` (`127.0.0.1:18090`) for GraphQL, JWT, and BOLA/IDOR testing with unit tests.

## Guided Exercises (Beginner to Advanced)

1. **Beginner — Guided OWASP Lessons (WebGoat):** Open `http://127.0.0.1:28080/WebGoat` and complete the HTTP basics, SQL injection, and JWT validation modules.
2. **Intermediate — Modern AppSec Assessment (Juice Shop & DVWA):** Inspect authentication, access control, and input validation controls on `127.0.0.1:23000` and `127.0.0.1:28081` using OWASP ZAP or Burp Suite CE.
3. **Advanced — Purple-Team Detection Validation:** Replay observed HTTP attack patterns against `SOC-Labs/suricata-lab` (`127.0.0.1:18081`) and `SOC-Labs/elastic-security-lab` to confirm detection rules fire accurately.

## MITRE ATT&CK Mapping

| Technique | Assessment Activity | SOC Validation Target |
| --- | --- | --- |
| `T1190` — Exploit Public-Facing Application | Web/API input & auth testing | `SOC-Labs/suricata-lab`, `SOC-Labs/Wazuh-labs/intermediate-lab` |
| `T1595.002` — Vulnerability Scanning | Controlled directory & banner review | `SOC-Labs/zeek-lab` (`Lab::Suspicious_Scanner_UA`) |

## Detection and Remediation Notes

- Enforce parameterized SQL queries, output encoding, server-side object ownership checks (preventing BOLA/IDOR), strict JWT algorithm pinning, and outbound URL allowlists (preventing SSRF).

## Troubleshooting

- **WebGoat startup takes ~30-40s:** Wait for healthcheck status `healthy` in `docker compose ps` before running `make test`.
- **Logs:** Run `make logs`.

## Teardown

```sh
make down
make reset
```

## References & Further Learning

- [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/)
- [DVWA](https://github.com/digininja/DVWA)
- [OWASP WebGoat](https://owasp.org/www-project-webgoat/)
- [OWASP crAPI](https://github.com/OWASP/crAPI)
