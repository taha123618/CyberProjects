# Reconnaissance and OSINT Lab

## Objective

Practice passive and active reconnaissance against a synthetic lab domain and two container targets. The lab teaches scope definition, DNS enumeration, subdomain discovery, service fingerprinting, and evidence recording without scanning public systems.

## Architecture

```mermaid
flowchart LR
  A[Analyst workstation] --> N[Nmap scanner]
  A --> D[DNS enumeration]
  A --> U[URL discovery]
  N --> T1[Recon target: internal container]
  D --> T1
  U --> T1
```

Network planes: `recon-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the DNS server and web target are also on `recon-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; the toolkit container stays only on `recon-lab`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Docker Engine and Docker Compose v2
- Nmap, `curl`, DNS tools, Nuclei/Gobuster/FFUF optional
- Minimum 2 GB RAM and 2 CPU cores

## Deployment

CoreDNS serves the synthetic `lab.test` zone; its TCP/UDP listener and the Nginx target are published only on loopback. All containers share the internal `recon-lab` bridge.

```sh
bash ../scripts/manage-lab.sh up reconnaissance-osint
dig @127.0.0.1 -p 15353 app.lab.test A
nmap -p 18080 -sV -sC -Pn 127.0.0.1
```

Expected DNS response is `127.0.0.1`; use port `18080` for the HTTP target. Never substitute a public domain or target.

Bind all exposed ports to `127.0.0.1`.

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.

## Exercises

1. Confirm authorization and scope for `lab.test` and the isolated lab subnet.
2. Enumerate DNS records with synthetic records only (`app.lab.test`, `api.lab.test`).
3. Run `nmap -sV -sC -Pn 127.0.0.1` against the loopback-published target.
4. Use Gobuster or FFUF only against the lab host.
5. Run Nuclei in passive/template mode, constrained to the lab host.
6. Record ownership, exposed services, evidence, and unknown external dependencies.

## Expected Results

- Asset inventory with DNS, IP, hostname, open ports, protocols, and service versions.
- A scoped wordlist or subdomain result set.
- No tests against public or third-party infrastructure.

## Security Considerations

- Restrict all active DNS/HTTP probing strictly to `127.0.0.1:15353`, `127.0.0.1:18080`, and internal container names on `recon-lab`.
- Never point Nuclei, Gobuster, or FFUF at public domains without written authorization.

## Remediation

Remove unnecessary DNS records and public exposure, minimize service banners, restrict DNS zone transfers, and document asset ownership.

## Troubleshooting & Cleanup

Check `docker compose ps` and bridge reachability. Run `docker compose down --volumes --remove-orphans`.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up reconnaissance-osint
bash ../scripts/manage-lab.sh exercise reconnaissance-osint
bash ../scripts/manage-lab.sh down reconnaissance-osint
```

## References & Further Learning

- [OWASP WSTG: Information Gathering](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/01-Information_Gathering/)
- [ProjectDiscovery Nuclei](https://docs.projectdiscovery.io/)
- [OWASP Amass](https://github.com/owasp-amass/amass)
- [ProjectDiscovery Subfinder](https://github.com/projectdiscovery/subfinder)
