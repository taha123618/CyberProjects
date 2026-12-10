# Infrastructure and System Security Lab

## Objective
Assess Linux and Windows misconfigurations, exposed services, local privilege boundaries, patch posture, and remediation options in dedicated lab VMs or containers.

## Architecture
An isolated Linux target and optional Windows target use a host-only lab network. The analyst VM has no route to production networks.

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

## Cleanup
Restore the VMs from a snapshot and remove lab-only accounts or firewall rules.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up infrastructure-security
bash ../scripts/manage-lab.sh exercise infrastructure-security
bash ../scripts/manage-lab.sh down infrastructure-security
```
