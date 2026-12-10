# Cloud and Container Security Lab

## Objective
Assess Dockerfiles, container images, Kubernetes manifests, IaC, IAM, logging, and network boundaries with maintained open-source tools.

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

## Example Commands
```sh
trivy image --severity HIGH,CRITICAL <authorized-lab-image>
checkov -d <authorized-iac-directory>
docker run --rm <lab-image>
```

## Remediation
Use pinned, minimal images; run as non-root; make rootfs read-only; drop capabilities; avoid Docker socket mounts; restrict Kubernetes RBAC; separate workloads; and enable workload/runtime logging. The local nginx fixture uses the unprivileged image variant, read-only root filesystem, no added capabilities, and an internal network.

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
