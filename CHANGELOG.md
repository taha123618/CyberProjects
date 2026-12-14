# Changelog

All notable changes to this project are listed here.

## Unreleased

### Added

- Tag-triggered GitHub Release workflow (`.github/workflows/release.yml`) generating CycloneDX SBOM (`Trivy`), MITRE ATT&CK Navigator layer artifact, and `SHA256SUMS.txt` after `make validate` and `make grade` pass.
- End-to-end PCAP -> Suricata (`eve.json`) and PCAP -> Zeek (`notice.log`) automated detection-regression tests in `.github/workflows/soc-labs-ci.yml`.
- Platform threat model (`docs/threat-model.md`), 90-minute end-to-end capstone walkthrough (`docs/capstone-walkthrough.md`), and browser `localStorage` progress tracker with JSON export/import in `dashboard/index.html`.
- Deterministic offline libpcap v2.4 training PCAP generator (`scripts/generate-sample-pcap.py` / `make pcap`) and SHA-pinned GitHub Pages portal deployment workflow (`.github/workflows/pages.yml`).
- Engine-level CI validation (`wazuh-analysisd -t` on all 4 custom Wazuh rule files and `yarac` compilation check on `lab_threats.yar`).
- Expanded MITRE ATT&CK Kill-Chain Sigma detections covering Defense Evasion (`T1070.004`, `T1562.001`), Lateral Movement (`T1021.004`), and Exfiltration (`T1048`) (24 total techniques).
- VS Code Dev Container / Codespaces workspace config (`.devcontainer/devcontainer.json`) and live CI badges in `README.md`.
- Zero-VM Active Directory BloodHound/Kerberos/ACL graph analyzer (`Penetration-Testing-Labs/active-directory/scripts/analyze_ad_graph.py`) and opt-in LocalStack AWS emulator (`cloud-container-security/localstack/compose.localstack.yml`).
- Auto-generated MITRE ATT&CK Navigator layer (`docs/mitre-attack-layer.json`) and coverage table (`docs/mitre-coverage.md`) via `scripts/generate-mitre-matrix.py` (`make mitre`).
- Executable Purple-Team data bridges (`scripts/purple-team/cowrie-to-misp.py`, `api-to-ecs.py`, and unit tests).
- Exact CVSS v3.1 base-score calculator and Markdown penetration test report generator (`Penetration-Testing-Labs/vulnerability-reporting/scripts/build_report.py`).
- Host pre-flight checker (`scripts/preflight.sh` / `make preflight`) and reusable Compose resource-limit overlays (`profiles/small-limits.yml`, `profiles/medium-limits.yml`).
- Repository security policy (`SECURITY.md`), PR template (`.github/PULL_REQUEST_TEMPLATE.md`), expanded `.github/dependabot.yml`, and advisory `shellcheck` + `hadolint` CI steps.
- Unified cross-collection lab CLI (`scripts/lab.sh`) and `Makefile` shortcuts (`list`, `up`, `down`, `status`, `check-ports`, `grade`).
- Centralized loopback port registry (`docs/ports.md`) and automated image-pinning / port-collision validator (`scripts/check-ports-and-pinning.py`).
- Cross-collection purple-team attack-to-detect playbooks (`docs/purple-team-tracks.md`).
- Insecure vs. hardened AWS Terraform and Kubernetes Pod IaC pairs in `Penetration-Testing-Labs/cloud-container-security/` with `Trivy` IaC config scanning in CI.
- Weekly scheduled live smoke-test GitHub Actions workflow (`.github/workflows/runtime-smoke.yml`).
- Zero-hardware offline 802.11 wireless posture auditor (`Penetration-Testing-Labs/wireless-security/scripts/analyze-capture.py`) with synthetic telemetry and unit tests.
- Offline self-grading scorecard (`scripts/grade.sh` / `make grade`).
- Interactive search, resource-tier filtering, and role-based learning tracks in `dashboard/index.html`.
- Inline Mermaid architecture diagrams across all 28 lab READMEs.
- Glossary of lab terms in `docs/glossary.md`.
- Contributing guide in `CONTRIBUTING.md`.
- Demo transcript in `docs/demo.md`.
- Lab picker, results export, and image prefetch scripts.
- Static dashboard in `dashboard/index.html`.
- Multi-arch toolkit build for amd64 and arm64.
- Dependabot config for Docker and GitHub Actions.
- Troubleshooting checklist in every lab README.
- Getting-started guide in `docs/getting-started.md`.
- Maintenance scripts: clean, backup, restore, and smoke test.
- Secret scan and optional docs lint in CI.
- `Makefile` targets: `validate`, `clean`, `smoke`, `backup`, `restore`, `lab-of-the-day`, `export-results`, `prefetch`.

## 1.0.0

### Added

- 17 SOC labs, including Wazuh tiers, Elastic, Security Onion, Suricata, Zeek, OSSIM, TheHive/Cortex, MISP, Velociraptor, honeypot, memory forensics, timeline forensics, and Sigma/YARA hunting.
- 11 penetration-testing labs, including recon, network, web app, API, cloud/container, Active Directory, wireless, password, infrastructure, DFIR, and reporting.
- Per-lab scripts for setup, start, stop, and validation.
- Collection validators and CI workflow.
