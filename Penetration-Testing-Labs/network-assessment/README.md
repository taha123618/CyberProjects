# Network Security Assessment Lab

## Objective
Teach port scanning, service enumeration, protocol analysis, TLS assessment, and firewall validation in an isolated container network.

## Architecture
Nmap scans a synthetic scan target on an internal bridge, while Wireshark/tcpdump or an analyst container records protocol metadata. No host network scanning is required.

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
