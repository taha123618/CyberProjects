# Infrastructure and System Security Lab

## Objective

Assess Linux and Windows misconfigurations, exposed services, local privilege boundaries, patch posture, and remediation options in dedicated lab VMs or containers.

## Architecture

An isolated Linux target and optional Windows target use a host-only lab network. The analyst VM has no route to production networks.

```mermaid
flowchart LR
  A["Analyst Host<br/>(127.0.0.1:18094)"] -->|"infrastructure-lab-edge (no NAT)"| D["pentest-dvwa<br/>(Web Posture Fixture)"]
  T["pentest-toolkit"] -->|"infrastructure-lab (internal: true)"| D
  T -->|"infrastructure-lab (internal: true)"| L["pentest-linux-audit-target<br/>(Non-Root Read-Only Alpine)"]
```

Network planes: `infrastructure-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the DVWA fixture (`pentest-dvwa`) is also on `infrastructure-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; the Linux audit target stays only on `infrastructure-lab`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Virtualization platform with host-only/internal networking
- Linux and Windows lab VMs
- Nmap, Metasploit Framework, and maintained local security checks
- Minimum 8 GB RAM for 2–3 VMs

## Docker DVWA Fixture

```sh
bash ../scripts/manage-lab.sh up infrastructure-security
curl --fail --show-error http://127.0.0.1:18094/
```

The Compose stack also provides a non-root, read-only Alpine audit target with no capabilities. Run `docker exec pentest-linux-audit-target id` and verify `/etc/passwd` is not writable. Use DVWA only for documented, low-impact web misconfiguration checks. Actual privilege-escalation exercises still require dedicated Linux/Windows VMs.

## Exercises

1. Inventory operating system, services, scheduled tasks, patches, and exposed shares.
2. Test least privilege and unsafe service permissions.
3. Assess weak local credentials using dedicated test accounts only.
4. Reproduce one documented privilege escalation path.
5. Stop at proof of unauthorized access; do not persist or alter unrelated state.
6. Verify the remediation and regression test.

## Expected Results

Evidence-linked findings for OS hardening, patching, service permissions, credential exposure, and least privilege.

## Remediation

Patch systems, remove local admin reuse, restrict service ACLs, rotate secrets, disable unnecessary services, and enable EDR auditing.

## Troubleshooting

- **DVWA shows the setup page or refuses login**: complete the database setup at `/setup.php` once, then log in with the documented default lab credentials and change them immediately. The container is disposable — recreate it rather than leaving weak credentials.
- **`docker exec pentest-linux-audit-target id` shows `nobody`**: this is correct. The audit target intentionally runs as `65534:65534` with `read_only: true` so you can verify that `/etc/passwd` is not writable and that no capabilities are held.
- **Port `18094` already bound**: another run is active. Stop it with `bash ../scripts/manage-lab.sh down infrastructure-security`.
- **`pentest-toolkit:local` image is missing**: the toolkit image builds from `../toolkit`. Run `bash ../scripts/manage-lab.sh up infrastructure-security` again, or build it once with `docker build -t pentest-toolkit:local Penetration-Testing-Labs/toolkit`.
- **Metasploit is not available in a container**: the Alpine fixtures deliberately exclude it. Run Metasploit from your analyst host or a dedicated lab VM, pointed only at the isolated lab range.
- **Privilege-escalation exercises have no target**: the Docker fixtures are posture checks only. Actual local escalation needs the dedicated Linux/Windows VMs described under **Prerequisites**.

## Cleanup

Restore the VMs from a snapshot and remove lab-only accounts or firewall rules.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up infrastructure-security
bash ../scripts/manage-lab.sh exercise infrastructure-security
bash ../scripts/manage-lab.sh down infrastructure-security
```

## References & Further Learning

- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks)
- [Lynis Documentation](https://cisofy.com/documentation/lynis/)
- [Metasploit Documentation](https://docs.metasploit.com/)
- [NIST SP 800-115: Technical Security Testing](https://csrc.nist.gov/pubs/sp/800/115/final)
