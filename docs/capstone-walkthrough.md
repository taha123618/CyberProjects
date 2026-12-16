# 90-Minute End-to-End Capstone Walkthrough ("Incident Zero")

This guided capstone chains reconnaissance, web/API validation, NIDS/NSM detection engineering, threat hunting, and CVSS v3.1 executive reporting across both `Penetration-Testing-Labs/` and `SOC-Labs/`.

## Prerequisites

```sh
make preflight   # Confirm RAM, disk, Docker daemon, and free 127.0.0.1 ports
make validate    # Confirm all 28 labs pass static & safety checks
make grade       # Confirm 13/13 offline self-grading checks pass
```

## Phase 1 — Reconnaissance & Asset Inventory (15 min)

```sh
make up LAB=reconnaissance-osint
bash Penetration-Testing-Labs/scripts/manage-lab.sh exercise reconnaissance-osint
make down LAB=reconnaissance-osint
```

- **Deliverable**: Confirmed DNS records (`app.lab.test` via `127.0.0.1:15353`) and HTTP fingerprint (`127.0.0.1:18080`) recorded under `Penetration-Testing-Labs/reconnaissance-osint/evidence/`.

## Phase 2 — Controlled Web & API Vulnerability Validation (25 min)

```sh
# 1. Web Application Security (OWASP Juice Shop + synthetic SQLi target)
bash Penetration-Testing-Labs/scripts/manage-lab.sh exercise web-app-security
make down LAB=web-app-security

# 2. API & Microservices Security (JWT, BOLA/IDOR, missing rate limits)
bash Penetration-Testing-Labs/scripts/manage-lab.sh exercise api-microservices-security
make down LAB=api-microservices-security
```

- **Deliverable**: Confirmed SQLi output (`sqlmap-item.txt`), Nuclei/ZAP findings, and cross-tenant IDOR evidence (`idor-user.json`, `idor-orders.json`).

## Phase 3 — Detection Engineering & Threat Hunting (30 min)

1. **Generate & Inspect Synthetic Network Attack PCAP**:

   ```sh
   make pcap
   ls -lh SOC-Labs/security-onion-lab/pcaps/synthetic-training.pcap
   ```

2. **Verify Live Suricata & Zeek Detections**:

   ```sh
   make up LAB=suricata-lab
   SURICATA_LAB_AUTHORIZED=I_OWN_THIS_LAB bash SOC-Labs/suricata-lab/scripts/simulate-attacks.sh --yes
   # Triage SIDs 2000101-2000105 in EveBox at http://127.0.0.1:15636
   make down LAB=suricata-lab CLEAN=--clean
   ```

3. **Run Purple-Team Bridges & Sigma Kill-Chain Hunt**:

   ```sh
   python3 scripts/purple-team/cowrie-to-misp.py --sample --out-dir /tmp/capstone-cti
   python3 scripts/purple-team/api-to-ecs.py --sample --output /tmp/capstone-ecs.jsonl
   python3 SOC-Labs/sigma-yara-hunting-lab/scripts/run-hunt.py
   rm -rf /tmp/capstone-cti /tmp/capstone-ecs.jsonl
   ```

## Phase 4 — CVSS v3.1 Scoring & Executive Penetration Test Report (20 min)

1. Score your confirmed findings and generate a prioritized Markdown report:

   ```sh
   python3 Penetration-Testing-Labs/vulnerability-reporting/scripts/build_report.py \
     --input Penetration-Testing-Labs/vulnerability-reporting/samples/sample-findings.json \
     --output Penetration-Testing-Labs/vulnerability-reporting/reports/capstone-report.md
   ```

2. Export all collected engagement evidence into a single archive:

   ```sh
   make export-results
   ```

3. Review MITRE ATT&CK coverage across your detections in [docs/mitre-coverage.md](mitre-coverage.md) and clean up any remaining containers with `make clean`.
