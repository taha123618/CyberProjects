# Security Policy

## Authorized Lab Use Only

This repository contains intentionally vulnerable training targets, defensive detection rules, and security assessment exercises designed **exclusively** for isolated local lab networks, loopback-bound containers (`127.0.0.1`), or private virtual machines you own or have explicit written authorization to test.

Never:

- Publish intentionally vulnerable lab containers or management UIs on `0.0.0.0` or public networks.
- Run offensive or attack-simulation scripts against third-party, production, or shared systems.
- Commit real credentials, private keys, or live customer data into this repository.

## Security Controls Enforced in CI

Every pull request runs automated checks in [.github/workflows/soc-labs-ci.yml](.github/workflows/soc-labs-ci.yml):

- Loopback-only (`127.0.0.1` / `::1`) port bindings and internal/masquerade-disabled bridge isolation (`check-compose-safety.py`).
- Zero `:latest` container tags and zero unintended loopback port collisions (`scripts/check-ports-and-pinning.py`).
- Secret scanning (`gitleaks`) and secret-hygiene regex checks.
- Trivy IaC configuration scanning on hardened Terraform & Kubernetes baselines.
- Shell (`bash -n` / `shellcheck`), Python, XML, YAML, and Dockerfile (`hadolint`) checks.

## Reporting a Security Issue in Lab Infrastructure

If you discover a security defect in the lab automation, scripts, Dockerfiles, or host-isolation boundaries (for example, accidental public port exposure, command injection, or unintended host filesystem access), please open a private security advisory on GitHub or report it directly to the repository maintainers before disclosing publicly. Include the affected file path, reproduction steps in an isolated environment, and the smallest effective fix.
