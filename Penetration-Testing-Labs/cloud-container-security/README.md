# Cloud and Container Security Lab

## Objective

Assess Dockerfiles, container images, Kubernetes manifests, IaC, IAM, logging, and network boundaries with maintained open-source tools.

## Architecture

```mermaid
flowchart LR
  subgraph host["Analyst host (trusted)"]
    M["scripts/manage-lab.sh"]
    SCAN["Trivy / Checkov /\nDocker Bench / kube-bench\n(optional image scan)"]
    IAC["checkov-lab.yaml\nkubernetes/lab-pod.yaml"]
  end
  subgraph net["container-lab (internal: true)"]
    APP["pentest-cloud-sample\nnginx-unprivileged 1.27-alpine\nread_only rootfs + cap_drop: ALL\nno-new-privileges"]
  end
  M -->|"127.0.0.1:18092 → 8080"| APP
  M -->|"docker inspect\nposture evidence"| APP
  SCAN -->|"offline static review"| IAC
```

The only host binding is loopback `127.0.0.1:18092`; the `container-lab` bridge is `internal: true`, so the fixture has no outbound or inbound path beyond the analyst's loopback. Scanners run on the host and never need credentials or internet access for the local fixtures.

Network planes: `container-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the fixture (`pentest-cloud-sample`) is also on `container-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; no other service joins the edge. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Docker Engine
- Trivy, Checkov, Docker Bench for Security, and optionally kube-bench
- Minimum 4 GB RAM

## Deployment

```sh
bash ../scripts/manage-lab.sh up cloud-container-security
curl --fail --show-error http://127.0.0.1:18092/
docker inspect pentest-cloud-sample
```

## Exercises

1. Scan a deliberately vulnerable lab image with Trivy.
2. Run Docker Bench against the lab host.
3. Use Checkov against lab Terraform/CloudFormation or Kubernetes YAML.
4. Identify root containers, writable root filesystems, host mounts, excess capabilities, and exposed secrets.
5. Review optional AWS lab resources with read-only credentials in a dedicated account; no cloud credentials are required by the local lab.
6. Apply and validate the smallest effective fix.

## Expected Results

- `curl --fail http://127.0.0.1:18092/` returns the nginx welcome page, confirming the fixture is reachable only over loopback.
- `docker inspect pentest-cloud-sample` reports `ReadonlyRootfs: true`, `CapDrop: ["ALL"]`, and `no-new-privileges` in `HostConfig`, which is the posture evidence the exercise captures.
- `trivy image` on the lab image lists any HIGH/CRITICAL package or base-image findings with fixed versions where available.
- `checkov -d .` reviews `checkov-lab.yaml` and reports the intentionally missing controls (for example encryption or logging), giving you concrete findings to remediate.
- `kubernetes/lab-pod.yaml` is the hardened counter-example and should pass a policy scanner with no root, host-mount, or privilege errors.

## Example Commands

```sh
# Compare intentionally misconfigured AWS Terraform & Kubernetes manifests vs hardened baselines:
trivy config --severity HIGH,CRITICAL insecure/
trivy config --severity HIGH,CRITICAL hardened/
checkov -d insecure/
checkov -d hardened/

# Scan a specific container image:
trivy image --severity HIGH,CRITICAL nginxinc/nginx-unprivileged:1.27-alpine
```

- `insecure/` contains [insecure_aws.tf](insecure/insecure_aws.tf) (public S3 block disabled, `0.0.0.0/0` SSH security group, wildcard IAM policy) and [insecure-pod.yaml](insecure/insecure-pod.yaml) (`privileged: true`, `hostNetwork: true`, `runAsUser: 0`).
- `hardened/` contains [hardened_aws.tf](hardened/hardened_aws.tf) (KMS-encrypted versioned private S3, `/32` SSH CIDR, least-privilege IAM) and [hardened-pod.yaml](hardened/hardened-pod.yaml) (non-root `10001`, `seccompProfile: RuntimeDefault`, `readOnlyRootFilesystem: true`, `drop: ["ALL"]`) — automatically verified by Trivy in CI.

## Optional Offline AWS API Emulation (LocalStack)

To practice live `aws` CLI S3/IAM/STS enumeration locally without an AWS account (no `docker.sock` mounted, loopback-only `127.0.0.1:14566`):

```sh
docker compose -f localstack/compose.localstack.yml up -d
LAB_CLOUD_AUTHORIZED=I_OWN_THIS_LAB bash scripts/seed-localstack.sh
docker compose -f localstack/compose.localstack.yml down -v --remove-orphans
```

## Remediation

Use pinned, minimal images; run as non-root; make rootfs read-only; drop capabilities; avoid Docker socket mounts; restrict Kubernetes RBAC; separate workloads; and enable workload/runtime logging. The local nginx fixture uses the unprivileged image variant, read-only root filesystem, no added capabilities, and an internal network.

## Troubleshooting

- **`manage-lab.sh` refuses to start the lab**: it validates loopback-only bindings and the `internal: true` network. Revert any local edit that publishes `0.0.0.0` or removes the internal network.
- **Port `18092` already bound**: another run is active. `bash ../scripts/manage-lab.sh down cloud-container-security`, then start again.
- **Container starts but the page is unreachable**: the unprivileged nginx image listens on `8080`, not `80`. The published mapping is `127.0.0.1:18092:8080`; keep it intact.
- **Image pull fails offline**: `nginxinc/nginx-unprivileged:1.27-alpine` must be available locally (`docker pull` it once on a connected host).
- **`trivy` fails on its first run**: it downloads the vulnerability database. Run it once with internet access, or point `TRIVY_OFFLINE_SCAN=true` / `--skip-db-update` at a cached DB.
- **`docker inspect pentest-cloud-sample` returns nothing**: the container name comes from `container_name`; confirm with `docker ps --filter name=pentest-cloud-sample` and start the lab if it is absent.
- **Writing to the container fails with `Read-only file system`**: expected — only `/tmp` is a tmpfs. Use the mounted/`tmpfs` paths, or it is a deliberate hardening control you are verifying.

## Cleanup

Remove lab containers, scanner caches, temporary manifests, and dummy cloud resources.

The CloudFormation and Kubernetes fixtures are local review material only. This lab does not provision paid or public cloud resources.

## Exercise Entrypoints

```sh
bash ../scripts/manage-lab.sh up cloud-container-security
bash ../scripts/manage-lab.sh exercise cloud-container-security
bash ../scripts/manage-lab.sh down cloud-container-security
```

The `kubernetes/lab-pod.yaml` manifest is intentionally hardened and can be scanned with kube-bench or a maintained Kubernetes policy scanner. `checkov-lab.yaml` provides a minimal CloudFormation resource for local IaC review.

## References & Further Learning

- [Trivy Documentation](https://trivy.dev/)
- [Checkov Documentation](https://www.checkov.io/)
- [OWASP Docker Top 10](https://owasp.org/www-project-docker-top-10/)
- [Kubernetes Security Concepts](https://kubernetes.io/docs/concepts/security/)
