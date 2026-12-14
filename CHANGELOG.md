# Changelog

All notable changes to this project are listed here.

## Unreleased

### Added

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
