# Cloud & Container Security Range (LocalStack IAM + Kubernetes Goat Guide)

> **Authorized Local Use Only:** Emulates AWS IAM, S3, STS, and Secrets Manager locally via LocalStack on `127.0.0.1:24566` with synthetic dummy credentials (`test`/`test`) — zero cloud spend and zero interaction with live AWS accounts.

## Purpose and Learning Objectives

Combines a local AWS IAM/S3 misconfiguration emulator (LocalStack `4.2.0`), a hardened container baseline (`cap_drop: ALL`, `read_only: true`, non-root Nginx), and a local `kind` + OWASP Kubernetes Goat workflow alongside `Penetration-Testing-Labs/cloud-container-security` Terraform/Kubernetes Trivy baselines.

- Audit overly permissive IAM inline policies (`s3:*` on `*`) and S3 bucket access controls in LocalStack.
- Verify container runtime hardening (`ReadonlyRootfs`, `CapDrop`, `no-new-privileges`).
- Deploy OWASP Kubernetes Goat safely on a local loopback `kind` cluster for Kubernetes RBAC and pod-security exercises.

## Architecture

```mermaid
flowchart LR
  CLI["AWS CLI / Trivy / Checkov (127.0.0.1)"] -->|"127.0.0.1:24566"| LS["LocalStack 4.2.0 (IAM, S3, STS, Secrets)"]
  CLI -->|"127.0.0.1:28092"| CNT["Hardened Container Target (read_only, cap_drop: ALL)"]
  LS --- INT["cloud_internal (internal: true)"]
  CNT --- INT
```

## Prerequisites and Hardware Sizing

- **Minimum:** 2 CPU cores, 2 GB RAM, 4 GB disk, Docker Compose v2.
- **Recommended (with optional `kind` + Kubernetes Goat):** 4 CPU cores, 6 GB RAM.

## Port Map and Credentials

| Service | Host Binding | Container Port | Notes |
| --- | --- | --- | --- |
| LocalStack AWS Emulator | `127.0.0.1:24566` | `4566/tcp` | Synthetic IAM, S3, STS, Secrets Manager |
| Hardened Container Target | `127.0.0.1:28092` | `8080/tcp` | Non-root `nginx-unprivileged`, `read_only: true` |

| Credential | Value | Notes |
| --- | --- | --- |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | `test` / `test` | LocalStack emulator only; never valid in real AWS |

## Quick Start

```sh
cd Penetration-Testing-Labs/cloud-container-range
make setup
make up
make test
```

## Guided Exercises (Beginner to Advanced)

1. **Beginner — Enumerate LocalStack IAM & S3 Posture:** Point `aws --endpoint-url=http://127.0.0.1:24566 iam list-user-policies --user-name lab-cloud-auditor` and identify the wildcard `s3:*` inline policy seeded by `init/seed-iam-s3.sh`.
2. **Intermediate — IaC & Container Hardening Verification:** Scan `Penetration-Testing-Labs/cloud-container-security/insecure/` vs. `hardened/` with `trivy config` and inspect `pt-cloud-container-target` capabilities via `docker inspect`.
3. **Advanced — Local Kubernetes Goat Sandbox:** Create an isolated local `kind` cluster (`kind create cluster --name k8s-goat-lab`) and follow official OWASP Kubernetes Goat (`https://github.com/madhuakula/kubernetes-goat`) scenarios with Pod Security Standards (`restricted`) enforced on remediation.

## MITRE ATT&CK Mapping

| Technique | Scenario | Defensive Control |
| --- | --- | --- |
| `T1078.004` — Cloud Accounts | Overly permissive IAM inline policies | Least-privilege IAM, SCP guardrails, Access Analyzer |
| `T1611` — Escape to Host | Container privilege / mount posture auditing | `cap_drop: ALL`, non-root UID, `read_only: true`, PSS `restricted` |

## Detection and Remediation Notes

- Replace wildcard IAM policies (`Action: "*"` / `Resource: "*"`) with scoped bucket ARNs and enforce Trivy/Checkov IaC gates in CI before deployment.

## Troubleshooting

- **LocalStack health takes ~15-20s:** Wait for `docker compose ps` to report `healthy`, then run `make test`.

## Teardown

```sh
make down
make reset
```

## References & Further Learning

- [LocalStack Documentation](https://docs.localstack.cloud/)
- [CIS Docker Benchmark](https://www.cisecurity.org/benchmark/docker)
- [Kubernetes Security Concepts](https://kubernetes.io/docs/concepts/security/)
- [Kubernetes Goat](https://github.com/madhuakula/kubernetes-goat)
