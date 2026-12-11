# Penetration Testing and Ethical Hacking Home Labs

These labs cover the authorized penetration-testing lifecycle. They supplement the repository's defensive [SOC labs](../SOC-Labs/README.md) and should be run only on isolated networks, intentionally vulnerable targets, or systems you own.

## Docker Lab Management

Nine domain labs ship Docker Compose targets. The shared manager refuses to start a Compose file unless published ports are loopback-only, the assessment plane is internal, and any port-publishing edge bridge has IP masquerading disabled. The same check runs in CI:

```sh
bash Penetration-Testing-Labs/scripts/manage-lab.sh up web-app-security
bash Penetration-Testing-Labs/scripts/validate-pentest-labs.sh
bash Penetration-Testing-Labs/scripts/manage-lab.sh exercise web-app-security
bash Penetration-Testing-Labs/scripts/manage-lab.sh down web-app-security
```

Use `bash Penetration-Testing-Labs/scripts/manage-lab.sh report vulnerability-reporting` for the reporting lab's guarded local-header review. Run `bash Penetration-Testing-Labs/scripts/manage-lab.sh` without arguments to list all available commands.

## Lab Catalog

| Domain | Lab | Primary Tools | Deployment |
|---|---|---|---|
| Reconnaissance & OSINT | [Reconnaissance and OSINT](reconnaissance-osint/README.md) | DNS tools, Nmap, Nuclei, passive OSINT sources | Docker + host CLI |
| Network Assessment | [Network Security Assessment](network-assessment/README.md) | Nmap, Nmap NSE, testssl.sh, Wireshark | Docker |
| Web Security | [Web Application Security](web-app-security/README.md) | OWASP ZAP, Nuclei, Burp Community, Juice Shop | Docker |
| Infrastructure | [Infrastructure and System Security](infrastructure-security/README.md) | Linux privilege checks, Metasploit, Nmap, Trivy | Docker + VM |
| Active Directory | [Active Directory Security](active-directory/README.md) | BloodHound Community Edition, Impacket, Rubeus concepts | VM/isolated range |
| Passwords | [Password Security](password-security/README.md) | John the Ripper, Hashcat, synthetic hashes | Docker + host CLI |
| Wireless | [Wireless Security](wireless-security/README.md) | Aircrack-ng workflow, controlled AP | Physical/Vmware lab |
| Cloud & Containers | [Cloud and Container Security](cloud-container-security/README.md) | Trivy, Checkov, Docker Bench, kube-bench | Docker |
| APIs & Microservices | [API and Microservices Security](api-microservices-security/README.md) | OWASP ZAP, curl, JWT tooling | Docker |
| DFIR | [Digital Forensics and Incident Response](digital-forensics-incident-response/README.md) | Velociraptor, Volatility concepts, timeline tools | Docker/VM |
| Reporting | [Vulnerability Assessment and Reporting](vulnerability-reporting/README.md) | CVSS, Nuclei, report templates | Any |

## Common Workflow

1. **Scope**: Document the target, in-scope hosts, time window, and prohibited actions.
2. **Rule of engagement**: Require explicit authorization and a rollback point.
3. **Reconnaissance**: Confirm asset ownership and inventory exposed services.
4. **Assessment**: Use controlled, low-impact checks before exploitation.
5. **Validation**: Reproduce findings locally and collect exact evidence.
6. **Remediation**: Record the smallest effective fix and regression check.
7. **Report**: Assign CVSS 3.1/4.0, likelihood, impact, evidence, and remediation.

## Safety Baseline

```text
Authorized target only -> loopback/internal lab network -> least-privilege service account
-> non-destructive validation -> evidence capture -> containment -> cleanup
```
