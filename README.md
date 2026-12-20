# Cybersecurity Home Lab and Practical Security Engineering Platform

[![Security Validation](https://github.com/taha123618/CyberProjects/actions/workflows/soc-labs-ci.yml/badge.svg)](https://github.com/taha123618/CyberProjects/actions/workflows/soc-labs-ci.yml)
[![Weekly Lab Smoke Tests](https://github.com/taha123618/CyberProjects/actions/workflows/runtime-smoke.yml/badge.svg)](https://github.com/taha123618/CyberProjects/actions/workflows/runtime-smoke.yml)
[![Live Lab Catalog](https://img.shields.io/badge/Live%20Lab%20Catalog-GitHub%20Pages-0969da?logo=github)](https://taha123618.github.io/CyberProjects/)

This repository provides isolated, reproducible defensive and offensive security labs for authorized training. Open directly in VS Code Dev Containers or GitHub Codespaces using [.devcontainer/devcontainer.json](.devcontainer/devcontainer.json) for a pre-configured CLI toolchain (`python3`, `shellcheck`, `yara`, `nmap`, `openssl`, Docker).

## Getting Started

See [docs/getting-started.md](docs/getting-started.md) for a short first-run guide.

## Demo

See [docs/demo.md](docs/demo.md) for a sample first lab run. See [docs/glossary.md](docs/glossary.md) for key terms. See [CONTRIBUTING.md](CONTRIBUTING.md) to add or change a lab. See [CHANGELOG.md](CHANGELOG.md) for recent changes. The static dashboard at [dashboard/index.html](dashboard/index.html) links the main guides.

## Lab Collections

| Collection | Purpose | Start Here |
|---|---|---|
| [SOC-Labs](SOC-Labs/README.md) | SIEM, XDR, NIDS/NIPS, NSM, SOAR, Graylog, AD Telemetry, CTI, DFIR, detection engineering (20 labs) | [SOC lab index](SOC-Labs/README.md) |
| [Penetration-Testing-Labs](Penetration-Testing-Labs/README.md) | Reconnaissance, network/pivoting, OWASP web/API, infrastructure, AD/ADCS, cloud/LocalStack, DFIR, CVSS reporting, secrets scanning, and isolated analyst workstation (17 labs + toolkit) | [Pentest lab index](Penetration-Testing-Labs/README.md) |

## Validation

Both lab collections ship static validators that check shell/Python syntax, Compose configuration, loopback-only bindings, internal networks, documentation links, and lab fixtures without starting containers:

```sh
bash SOC-Labs/scripts/validate-all.sh
bash Penetration-Testing-Labs/scripts/validate-pentest-labs.sh
```

Each SOC lab also has its own `scripts/validate.sh` for local, single-lab checks, while `Penetration-Testing-Labs` provides `bash Penetration-Testing-Labs/scripts/manage-lab.sh validate`. On Linux or macOS hosts with Docker, run `bash Penetration-Testing-Labs/scripts/manage-lab.sh up <lab>` to start a containerised target via the shared, safety-checked manager.

## Maintenance

- `make validate` runs image-pinning/port-collision checks, the catalog/port-docs/README-structure check (`make check-catalog`), and both collection validators.
- `make list` / `make up LAB=<name>` / `make down LAB=<name>` / `make status` manage any lab via [scripts/lab.sh](scripts/lab.sh).
- `make check-ports` verifies zero `:latest` image tags and zero loopback port collisions against [docs/ports.md](docs/ports.md).
- `make grade` runs the offline 13-check self-grading scorecard ([scripts/grade.sh](scripts/grade.sh)) across SOC and Pentest unit tests, Sigma hunting, Purple-Team bridges, CVSS reporting, wireless auditing, MITRE coverage, and cloud IaC baselines.
- `make preflight` checks host RAM, disk, Docker daemon, and loopback port availability ([scripts/preflight.sh](scripts/preflight.sh)).
- `make mitre` regenerates the MITRE ATT&CK Navigator layer ([docs/mitre-attack-layer.json](docs/mitre-attack-layer.json)) and matrix ([docs/mitre-coverage.md](docs/mitre-coverage.md)).
- Governance & guides: [SECURITY.md](SECURITY.md) · [docs/safe-usage-disclaimer.md](docs/safe-usage-disclaimer.md) · [docs/lab-selection-guide.md](docs/lab-selection-guide.md) · [docs/threat-model.md](docs/threat-model.md) · [docs/capstone-walkthrough.md](docs/capstone-walkthrough.md) · [docs/purple-team-tracks.md](docs/purple-team-tracks.md) · [docs/mitre-coverage.md](docs/mitre-coverage.md) · [docs/ports.md](docs/ports.md) · [profiles/README.md](profiles/README.md).
- `make clean` stops all labs and removes volumes.
- `make backup` / `make restore` save and restore Docker volumes.
- `make smoke` runs a smoke test on a small lab.
- `make lab-of-the-day` prints a random lab and how to start it.
- `make export-results` collects evidence folders into `lab-results.tar.gz`.
- `make prefetch` pulls base images for offline use.
- Cross-collection guides: [docs/purple-team-tracks.md](docs/purple-team-tracks.md) · [docs/ports.md](docs/ports.md) · [profiles/README.md](profiles/README.md).

Dependabot checks the toolkit image and GitHub Actions every week: [.github/dependabot.yml](.github/dependabot.yml). The shared toolkit builds for both `linux/amd64` and `linux/arm64` ([toolkit README](Penetration-Testing-Labs/toolkit/README.md)).

## Lab Status

| Collection | Labs | Heavy Resources | Needs VM |
|---|---|---|---|
| SOC-Labs | 20 | soc-stack, enterprise, Security Onion, OSSIM | Security Onion, OSSIM |
| Penetration-Testing-Labs | 17 (+ toolkit) | Active Directory, Wireless | Active Directory, Wireless |

## General Safety Rules

- Run only against systems you own or are explicitly authorized to assess.
- Keep vulnerable targets on isolated Docker networks or private lab VLANs/host-only adapters.
- Never publish management interfaces or vulnerable services to `0.0.0.0` or the public internet.
- Use documentation, dummy credentials, RFC 5737 addresses, and synthetic domains for lab traffic.
- Stop and remove lab services when an exercise is complete.

## Repository Map

```text
CyberProjects/
├── README.md
├── CONTRIBUTING.md
├── CHANGELOG.md
├── Makefile
├── dashboard/                      # static index page
├── docs/                           # getting-started, demo, glossary
├── profiles/                       # resource profiles
├── scripts/                        # clean, backup, restore, smoke, picker, export
├── .github/                        # CI workflow and dependabot
├── SOC-Labs/
│   ├── Wazuh-labs/                 # 3 tiers: beginner, intermediate, advanced
│   ├── ad-telemetry-lab/
│   ├── elastic-security-lab/
│   ├── opensearch-graylog-lab/
│   ├── security-onion-lab/
│   ├── suricata-lab/
│   ├── zeek-lab/
│   ├── ossim-lab/
│   ├── thehive-cortex-lab/
│   ├── misp-lab/
│   ├── velociraptor-lab/
│   ├── soar-automation-lab/
│   ├── sigma-yara-hunting-lab/
│   ├── honeypot-lab/
│   ├── memory-forensics-lab/
│   ├── timeline-forensics-lab/
│   ├── soc-stack-lab/
│   ├── enterprise-soc-lab/
│   ├── scripts/                    # validate-all.sh
│   └── ...                         # 20 labs total
└── Penetration-Testing-Labs/
    ├── reconnaissance-osint/
    ├── network-assessment/
    ├── web-app-security/
    ├── infrastructure-security/
    ├── active-directory/
    ├── password-security/
    ├── wireless-security/
    ├── cloud-container-security/
    ├── api-microservices-security/
    ├── digital-forensics-incident-response/
    ├── vulnerability-reporting/
    ├── web-api-range/
    ├── network-pivoting-range/
    ├── ad-attack-path-lab/
    ├── cloud-container-range/
    ├── attacker-workstation/
    ├── toolkit/                    # shared pinned scanner image
    └── scripts/                    # manage-lab.sh, validate-pentest-labs.sh
```

`SOC-Labs/` contains 20 labs (the three-tier Wazuh progression plus 17 standalone platforms). `Penetration-Testing-Labs/` contains 17 labs (12 domain labs and 5 multi-service ranges) plus the shared toolkit and management scripts. That is 37 labs in total.
