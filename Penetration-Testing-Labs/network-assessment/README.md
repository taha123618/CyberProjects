# Network Security Assessment Lab

## Objective

Teach port scanning, service enumeration, protocol analysis, TLS assessment, and firewall validation in an isolated container network.

## Architecture

Nmap scans a synthetic scan target on an internal bridge, while Wireshark/tcpdump or an analyst container records protocol metadata. No host network scanning is required.

```mermaid
flowchart LR
  H["Analyst Host<br/>(127.0.0.1:18443)"] -->|"network-lab-edge (no NAT)"| S["pentest-network-target<br/>(scan-target:80)"]
  T["pentest-network-toolkit<br/>(Nmap / OpenSSL / curl)"] -->|"network-lab (internal: true)"| S
```

Network planes: `network-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the scan target (`pentest-network-target`) is also on `network-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; the toolkit container stays only on `network-lab`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Docker Compose v2
- Nmap and Nmap NSE scripts
- testssl.sh or another maintained TLS scanner
- Minimum 2 GB RAM

## Deployment

```sh
bash ../scripts/manage-lab.sh up network-assessment
curl --fail --show-error http://127.0.0.1:18443/
```

The target is published only on `127.0.0.1`, and `network-lab` is an internal Docker network.

## Workflow

```sh
nmap -p 18443 -sT -sV -Pn 127.0.0.1
nmap -p 18443 --script safe,auth -Pn 127.0.0.1
```

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.

## Exercises

1. Map live hosts with an explicit lab CIDR.
2. Identify listening services and supported protocols.
3. Validate that management ports are blocked from untrusted networks.
4. Capture packet metadata and identify cleartext protocols.
5. Check TLS versions, certificates, cipher suites, and redirects.

## Expected Results

An inventory containing host, port, protocol, service, version, TLS posture, firewall observations, and CVSS-prioritized risks.

## Remediation

Disable unused services, bind management interfaces to loopback or private management networks, enforce modern TLS, and restrict source ranges.

## Troubleshooting

- **`nmap: command not found`**: either install Nmap on the analyst host or scan from the bundled toolkit container: `docker exec pentest-network-toolkit nmap -p 80 -sV -sC scan-target`.
- **Scanning `127.0.0.1:18443` from inside the lab fails**: containers reach the target as `scan-target:80`, not through the host loopback mapping. Use the host port only from the analyst host.
- **`nmap` reports the host as down**: the fixture is a loopback-published container, so keep `-Pn`; ICMP is not answered across the internal bridge.
- **`testssl.sh` is not in the toolkit image**: the image ships Nmap, `openssl`, `curl`, and web tooling. Install `testssl.sh` on the host or use `openssl s_client -connect 127.0.0.1:18443` for basic TLS inspection.
- **Toolkit image build needed**: `pentest-toolkit:local` is built from `../toolkit` on first `up`. If it is absent, re-run the manager or build it explicitly.
- **Nuclei template updates fail**: `network-lab` is `internal: true` with no internet. Update templates on the host and copy them into the lab, or run Nuclei from the host against the loopback port.
- **Port `18443` already bound**: stop the previous run with `bash ../scripts/manage-lab.sh down network-assessment`.

## Cleanup

```sh
bash ../scripts/manage-lab.sh down network-assessment
```

Delete packet captures containing synthetic credentials.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh exercise network-assessment
bash ../scripts/manage-lab.sh down network-assessment
```

## References & Further Learning

- [Nmap Reference Guide](https://nmap.org/book/man.html)
- [Nmap Scripting Engine](https://nmap.org/book/nse.html)
- [PTES: Penetration Testing Execution Standard](http://www.pentest-standard.org/)
- [testssl.sh](https://testssl.sh/)
