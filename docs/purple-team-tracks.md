# Purple-Team Attack-to-Detect Playbooks

These cross-collection scenarios connect `Penetration-Testing-Labs/` (controlled offensive validation) directly with `SOC-Labs/` (detection engineering, SIEM triage, CTI enrichment, and incident response).

> Run only against your isolated lab containers on `127.0.0.1` and internal Docker networks. Check [docs/ports.md](ports.md) before running two labs side by side.

```mermaid
flowchart LR
  P["Penetration-Testing-Labs<br/>(Controlled Validation)"] -->|"Telemetry & Evidence"| D["SOC-Labs<br/>(SIEM / NIDS / Zeek / CTI)"]
  D -->|"Alerts & Observables"| IR["TheHive / Cortex / Velociraptor<br/>(Triage & Containment)"]
  IR -->|"Detection Rule & Fix"| R["Hardening + Regression Test"]
```

## Track 1 — Web SQLi & Scanning -> Suricata IDS -> TheHive Case

- **Labs**: [web-app-security](../Penetration-Testing-Labs/web-app-security/README.md) (`3000`, `5001`), [suricata-lab](../SOC-Labs/suricata-lab/README.md) (`15636`, `18081`), [thehive-cortex-lab](../SOC-Labs/thehive-cortex-lab/README.md) (`19000`, `19001`).
- **Workflow**:
  1. Run the controlled SQLMap/FFUF/Nuclei exercise in `web-app-security` (`bash scripts/lab.sh exercise web-app-security`) and inspect the captured HTTP patterns in `evidence/sqlmap-item.txt` and `evidence/ffuf-directories.txt`.
  2. Start `suricata-lab` (`bash scripts/lab.sh up suricata-lab`) and compare those HTTP probes with `rules/local.rules` (`SID 2000101` scanner UA, `SID 2000103` SQLi `UNION SELECT`).
  3. Author a new Suricata rule (`SID 2000106`) detecting boolean-based SQLi patterns observed in `sqlmap-item.txt`, replay against `suricata-lab`, and confirm the alert appears in EveBox (`http://127.0.0.1:15636`).
  4. Escalate the confirmed alert into `thehive-cortex-lab` using `scripts/create-sample-alert.py` and document the parameterized-query fix in [report-template.md](../Penetration-Testing-Labs/vulnerability-reporting/report-template.md).

## Track 2 — API BOLA / Brute-Force -> Elastic Security KQL Hunting

- **Labs**: [api-microservices-security](../Penetration-Testing-Labs/api-microservices-security/README.md) (`18090`), [elastic-security-lab](../SOC-Labs/elastic-security-lab/README.md) (`15601`, `19200`).
- **Workflow**:
  1. Run `bash scripts/lab.sh exercise api-microservices-security` to observe repeated failed `/login` calls (missing rate limit) and cross-tenant `/api/users/<id>` IDOR reads (`evidence/rate-limit.txt`, `evidence/idor-user.json`).
  2. Start `elastic-security-lab` (`bash scripts/lab.sh up elastic-security-lab`), load the ECS detection rules (`bash scripts/load-rules.sh`), and transform synthetic API abuse events into ECS NDJSON with the included bridge script:

     ```sh
     python3 scripts/purple-team/api-to-ecs.py --sample --output SOC-Labs/elastic-security-lab/logs/api-abuse.jsonl
     ```

  3. Design an Elastic Security threshold detection rule (modeled on `lab-ssh-bruteforce-ecs` in `rules/detection-rules.json`) that alerts when a single `user.name` or `source.ip` queries `>= 5` distinct `url.path` user IDs within 2 minutes.
  4. Apply tenant-ownership enforcement in `api-microservices-security/app.py` and re-run `unittest` to verify the boundary fix.

## Track 3 — Cowrie Honeypot -> MISP Threat Intel -> Wazuh CDB & Active Response

- **Labs**: [honeypot-lab](../SOC-Labs/honeypot-lab/README.md) (`2222`), [misp-lab](../SOC-Labs/misp-lab/README.md) (`18543`), [Wazuh-labs/advanced-lab](../SOC-Labs/Wazuh-labs/advanced-lab/README.md) (`443`).
- **Workflow**:
  1. Start `honeypot-lab` (`bash scripts/lab.sh up honeypot-lab`) and simulate an SSH brute-force / command session against `127.0.0.1:2222` using synthetic test credentials from `config/userdb.txt`.
  2. Convert Cowrie JSON sessions directly into a MISP IOC bundle, Wazuh CDB list, and Suricata rules using the included bridge script:

     ```sh
     python3 scripts/purple-team/cowrie-to-misp.py --sample --out-dir SOC-Labs/misp-lab/output
     ```

  3. Load the exported CDB entries into `Wazuh-labs/advanced-lab/wazuh/lists/ioc-ips` (or `ioc-hashes`), re-run `configure-lab.sh`, and verify Wazuh fires the IOC rule and forwards the alert to the isolated `wazuh-adv-soar` webhook.

## Track 4 — Cloud IaC Misconfiguration -> Trivy / Checkov -> CI Policy Gate

- **Labs**: [cloud-container-security](../Penetration-Testing-Labs/cloud-container-security/README.md) (`18092`), [sigma-yara-hunting-lab](../SOC-Labs/sigma-yara-hunting-lab/README.md).
- **Workflow**:
  1. Scan `Penetration-Testing-Labs/cloud-container-security/insecure/` with `trivy config` or `checkov` to surface public S3, `0.0.0.0/0` SSH, wildcard IAM, and privileged Kubernetes Pod findings.
  2. Compare against `hardened/` (`hardened_aws.tf` + `hardened-pod.yaml`), which passes the `iac-security-scan` CI gate in [.github/workflows/soc-labs-ci.yml](../.github/workflows/soc-labs-ci.yml) with zero `HIGH`/`CRITICAL` findings.
