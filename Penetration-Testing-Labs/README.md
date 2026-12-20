# Penetration Testing and Ethical Hacking Home Labs

These labs cover the authorized penetration-testing lifecycle. They supplement the repository's defensive [SOC labs](../SOC-Labs/README.md) and should be run only on isolated networks, intentionally vulnerable targets, or systems you own.

## Docker Lab Management

Sixteen labs and ranges ship Docker Compose targets (all except the VM/hardware `active-directory` and `wireless-security` labs). The shared manager refuses to start a Compose file unless published ports are loopback-only, the assessment plane is internal, and any port-publishing edge bridge has IP masquerading disabled. The same check runs in CI:

```sh
bash Penetration-Testing-Labs/scripts/manage-lab.sh up web-app-security
bash Penetration-Testing-Labs/scripts/validate-pentest-labs.sh
bash Penetration-Testing-Labs/scripts/manage-lab.sh exercise web-app-security
bash Penetration-Testing-Labs/scripts/manage-lab.sh down web-app-security
```

Use `bash Penetration-Testing-Labs/scripts/manage-lab.sh report vulnerability-reporting` for the reporting lab's guarded local-header review. Run `bash Penetration-Testing-Labs/scripts/manage-lab.sh` without arguments to list all available commands.

## Lab Catalog

| Domain | Lab | Primary Tools | Deployment |
|---|---|---|---|
| Reconnaissance & OSINT | [Reconnaissance and OSINT](reconnaissance-osint/README.md) | DNS tools, Nmap, Nuclei, passive OSINT sources | Docker + host CLI |
| Network Assessment | [Network Security Assessment](network-assessment/README.md) | Nmap, Nmap NSE, testssl.sh, Wireshark | Docker |
| Web Security | [Web Application Security](web-app-security/README.md) | OWASP ZAP, Nuclei, Burp Community, Juice Shop | Docker |
| Infrastructure | [Infrastructure and System Security](infrastructure-security/README.md) | Linux privilege checks, Metasploit, Nmap, Trivy | Docker + VM |
| Active Directory | [Active Directory Security](active-directory/README.md) | BloodHound Community Edition, Impacket, Rubeus concepts | VM/isolated range |
| Passwords | [Password Security](password-security/README.md) | John the Ripper, Hashcat, synthetic hashes | Docker + host CLI |
| Wireless | [Wireless Security](wireless-security/README.md) | Offline 802.11 posture auditor (`analyze-capture.py`), Aircrack-ng workflow, controlled AP | Offline Python + Host/VM |
| Cloud & Containers | [Cloud and Container Security](cloud-container-security/README.md) | Trivy, Checkov, insecure/hardened AWS Terraform & Kubernetes manifests, Docker Bench | Docker + IaC CLI |
| APIs & Microservices | [API and Microservices Security](api-microservices-security/README.md) | OWASP ZAP, curl, JWT tooling | Docker |
| DFIR | [Digital Forensics and Incident Response](digital-forensics-incident-response/README.md) | Velociraptor, Volatility concepts, timeline tools | Docker/VM |
| Reporting | [Vulnerability Assessment and Reporting](vulnerability-reporting/README.md) | CVSS, Nuclei, report templates | Any |
| Range · Web/API | [OWASP Web & API Range](web-api-range/README.md) | OWASP Juice Shop, DVWA, WebGoat, crAPI guide | Docker (`Makefile`) |
| Range · Pivoting | [Multi-Subnet Network Pivoting Range](network-pivoting-range/README.md) | 3-tier DMZ &rarr; Corp &rarr; Vault PostgreSQL segmentation | Docker (`Makefile`) |
| Range · AD / ADCS | [Active Directory & ADCS Attack-Path Lab](ad-attack-path-lab/README.md) | OpenLDAP synthetic directory, Kerberos & ADCS ESC1 auditor | Docker + Python (`Makefile`) |
| Range · Cloud | [Cloud & Container Security Range](cloud-container-range/README.md) | LocalStack IAM/S3, hardened Nginx, Kubernetes Goat guide | Docker (`Makefile`) |
| Range · Workstation | [Analyst Workstation & Telemetry Sandbox](attacker-workstation/README.md) | Curated Alpine 3.24 CLI + benign ATT&CK beacon sandbox | Docker (`Makefile`) |
| Secrets | [Secrets Scanning & Credential Hygiene](secrets-scanning-lab/README.md) | Regex-based secrets scanner, synthetic leaky/clean repos | Docker (zero ports) |

## Shared Toolkit

The [toolkit](toolkit/README.md) image pins Nmap, Nuclei, Gobuster, FFuf, Nikto, SQLMap, and supporting tools. It builds for `linux/amd64` and `linux/arm64`, and every download is checked against a SHA-256 hash. Run `make prefetch` from the repository root to pull base images before working offline.

## Repository Tools

From the repository root:

```sh
make validate        # run image-pinning, port-registry, SOC, and pentest validators
make grade           # run offline 13-check self-grading scorecard
make list            # list all 37 labs across both collections
make up LAB=web-app-security  # start any lab via unified scripts/lab.sh CLI
make check-ports     # verify zero :latest tags and zero port collisions
make lab-of-the-day  # print a random lab and how to start it
make export-results  # collect evidence folders into one archive
make smoke           # start one lab and check container health
make clean           # stop labs and remove volumes
```

Every lab README has a troubleshooting checklist. See [../docs/ports.md](../docs/ports.md) for the port registry, [../docs/purple-team-tracks.md](../docs/purple-team-tracks.md) for cross-collection attack-to-detect playbooks, [../docs/glossary.md](../docs/glossary.md) for key terms, and [../CONTRIBUTING.md](../CONTRIBUTING.md) to add a lab.

## Common Workflow

```mermaid
flowchart LR
  S["1. Scope & RoE"] --> R["2. Recon & OSINT"] --> A["3. Assessment"] --> V["4. Validation"] --> F["5. Remediation"] --> Rep["6. CVSS Report"]
```

1. **Scope**: Document the target, in-scope hosts, time window, and prohibited actions.
2. **Rule of engagement**: Require explicit authorization and a rollback point.
3. **Reconnaissance**: Confirm asset ownership and inventory exposed services.
4. **Assessment**: Use controlled, low-impact checks before exploitation.
5. **Validation**: Reproduce findings locally and collect exact evidence.
6. **Remediation**: Record the smallest effective fix and regression check.
7. **Report**: Assign CVSS 3.1/4.0, likelihood, impact, evidence, and remediation.

## Resource Summary

- **Lightweight Docker labs and ranges** (`2–4 GB RAM`, `2 vCPU`): `reconnaissance-osint`, `network-assessment`, `web-app-security`, `password-security`, `cloud-container-security`, `api-microservices-security`, `digital-forensics-incident-response`, `infrastructure-security`, `vulnerability-reporting`, `web-api-range`, `network-pivoting-range`, `ad-attack-path-lab`, `cloud-container-range`, `attacker-workstation`, `secrets-scanning-lab`.
- **VM / Hardware labs** (`16 GB+ RAM` or dedicated Wi-Fi adapter): `active-directory` (VirtualBox/Vagrant Windows range) and `wireless-security` (Linux host/VM with monitor-capable adapter). See [../profiles/README.md](../profiles/README.md) for full resource profiles.

## Safety Baseline

```text
Authorized target only -> loopback/internal lab network -> least-privilege service account
-> non-destructive validation -> evidence capture -> containment -> cleanup
```
