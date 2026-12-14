# Changelog

All notable changes to this project are listed here.

## Unreleased

### Added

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
