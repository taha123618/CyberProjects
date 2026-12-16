# Lab Selection Guide

Choose the right lab based on your target cybersecurity role, experience level, and available host RAM. Run `make preflight` first to check available memory, disk space, and free `127.0.0.1` ports.

## Selection by Career Role

| Target Role | Start Here (Beginner) | Core Depth (Intermediate) | Flagship Proof (Advanced) |
| --- | --- | --- | --- |
| **SOC Analyst (Tier 1 / 2)** | `SOC-Labs/Wazuh-labs/beginner-lab`, `SOC-Labs/suricata-lab` | `SOC-Labs/Wazuh-labs/intermediate-lab`, `SOC-Labs/opensearch-graylog-lab`, `SOC-Labs/thehive-cortex-lab` | `SOC-Labs/soc-stack-lab`, `SOC-Labs/soar-automation-lab` |
| **Detection Engineer** | `SOC-Labs/sigma-yara-hunting-lab`, `SOC-Labs/zeek-lab` | `SOC-Labs/elastic-security-lab`, `SOC-Labs/ad-telemetry-lab` | `SOC-Labs/enterprise-soc-lab`, `SOC-Labs/Wazuh-labs/advanced-lab` |
| **Penetration Tester / AppSec** | `pentest-labs/web-api-range`, `Penetration-Testing-Labs/reconnaissance-osint` | `Penetration-Testing-Labs/api-microservices-security`, `pentest-labs/network-pivoting-range` | `pentest-labs/ad-attack-path-lab`, `Penetration-Testing-Labs/vulnerability-reporting` |
| **DFIR & Threat Hunter** | `SOC-Labs/velociraptor-lab`, `Penetration-Testing-Labs/digital-forensics-incident-response` | `SOC-Labs/memory-forensics-lab`, `SOC-Labs/timeline-forensics-lab` | `SOC-Labs/security-onion-lab`, `SOC-Labs/misp-lab` |
| **DevSecOps / Cloud Security** | `Penetration-Testing-Labs/cloud-container-security`, `pentest-labs/cloud-container-range` | `pentest-labs/attacker-workstation` | `SOC-Labs/enterprise-soc-lab` + GitHub Actions CI gates |

## Selection by Host Hardware

| Host RAM | Recommended Labs |
| --- | --- |
| **4 GB RAM (Small)** | `suricata-lab`, `zeek-lab`, `sigma-yara-hunting-lab`, `soar-automation-lab`, `honeypot-lab`, `memory-forensics-lab`, `timeline-forensics-lab`, `velociraptor-lab`, `pentest-labs/network-pivoting-range`, `pentest-labs/ad-attack-path-lab`, `pentest-labs/attacker-workstation`, and lightweight `Penetration-Testing-Labs/*` |
| **8 GB RAM (Medium)** | Everything in Small plus `Wazuh-labs/*`, `enterprise-soc-lab`, `elastic-security-lab`, `opensearch-graylog-lab`, `ad-telemetry-lab`, `thehive-cortex-lab`, `misp-lab`, `pentest-labs/web-api-range`, and `pentest-labs/cloud-container-range` (run one heavy stack at a time) |
| **16–32 GB+ RAM (Large)** | Everything in Medium plus `soc-stack-lab`, `security-onion-lab` VM, `active-directory` Windows Vagrant range, and simultaneous Purple-Team attack-to-detect tracks |

## Choosing Between `Penetration-Testing-Labs/` and `pentest-labs/`

- **`Penetration-Testing-Labs/`**: 11 domain-by-domain modules with automated unit tests (`api-microservices-security`, `active-directory`, `wireless-security`, `vulnerability-reporting`) and a shared SHA-256 pinned toolkit.
- **`pentest-labs/`**: 5 multi-service Docker Compose ranges (`web-api-range`, `network-pivoting-range`, `ad-attack-path-lab`, `cloud-container-range`, `attacker-workstation`), each with a standalone `Makefile` (`setup`, `up`, `down`, `reset`, `logs`, `test`) and Purple-Team pairing into `SOC-Labs/`.
