# AlienVault OSSIM Unified SIEM & Vulnerability Management Lab

A structured **AlienVault OSSIM** (Open Source Security Information Management) VM blueprint, custom correlation directive & parser pack, and companion Docker target lab under `SOC-Labs/ossim-lab/`.

> **Why VM + Companion Targets?** OSSIM is distributed as a custom x86_64 Debian appliance ISO combining SIEM correlation, OpenVAS/GVM vulnerability scanning, Nmap asset discovery, OSSEC HIDS, and Suricata IDS. This lab pairs a clean VM setup workflow with ready-to-deploy custom OSSIM directive XML, plugin parser config, and a safe syslog/HTTP target stack.

## Objectives & Use Cases

- Deploy OSSIM in an isolated x86_64 lab VM with built-in asset discovery (`Nmap`), vulnerability scanning (`OpenVAS`), and SIEM correlation.
- Write and install custom OSSIM correlation directives ([config/user_directives.xml](config/user_directives.xml)) and regex log-parser plugins ([config/lab-app-plugin.cfg](config/lab-app-plugin.cfg)).
- Emit controlled test syslog bursts ([scripts/emit-syslog.py](scripts/emit-syslog.py)) to verify event normalization, risk scoring (`Asset Value * Priority * Reliability`), and alarm generation.

## Architecture

```mermaid
flowchart LR
  subgraph VM["AlienVault OSSIM Appliance (x86_64 VM)"]
    S["SIEM Server + Correlation Engine"]
    V["OpenVAS Vulnerability Scanner"]
    A["Asset Discovery (Nmap)"]
  end
  subgraph Companion["Companion Lab (Docker / Host)"]
    E["scripts/emit-syslog.py"] -->|"UDP 514 (RFC 3164)"| S
    W["ossim-lab-target-web (127.0.0.1:18084)"]
  end
  V -.->|"Isolated Lab Subnet Scan"| W
```

## Prerequisites & Resources

- **OSSIM VM (x86_64)**: Minimum `8 GB RAM`, `4 vCPU`, `60 GB` disk, Host-Only / isolated lab bridge.
- **Companion Lab (Docker)**: `512 MB RAM`, free loopback port `127.0.0.1:18084`.

## Part 1 — OSSIM Appliance Deployment Blueprint

1. Download the official AlienVault OSSIM ISO (`https://cybersecurity.att.com/products/ossim`) and verify its checksum.
2. Create an x86_64 VM attached to an isolated Host-Only lab network (e.g., `192.168.56.20/24`).
3. Complete the installer, open `https://192.168.56.20`, create the admin user, and run **Environment -> Assets & Groups -> Add Assets / Asset Discovery** on your isolated lab subnet only.
4. Deploy the custom plugin & correlation directive onto the OSSIM VM:
   - Copy [config/lab-app-plugin.cfg](config/lab-app-plugin.cfg) to `/etc/ossim/agent/plugins/lab-app-plugin.cfg` and enable it via `ossim-setup`.
   - Merge [config/user_directives.xml](config/user_directives.xml) into `/etc/ossim/server/user.xml` and restart `ossim-server`.

## Part 2 — Companion Target & Syslog Testing

```sh
cd SOC-Labs/ossim-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Preview generated syslog events locally (`--dry-run`) or send to your OSSIM VM's isolated lab IP:
   ```sh
   python3 scripts/emit-syslog.py --dry-run
   # Replace with your isolated OSSIM VM IP:
   python3 scripts/emit-syslog.py 192.168.56.20 514
   ```
2. Run a scheduled **Environment -> Vulnerabilities -> Scan Jobs** against an authorized isolated lab VM and correlate vulnerability findings with SIEM alarms.

## Security Considerations

- Never run OSSIM OpenVAS scans against networks you do not own. Keep the OSSIM VM strictly on a Host-Only or isolated lab VLAN.
- Companion Docker containers run on `ossim-lab-net` (`internal: true`) with `127.0.0.1` loopback binding only.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop companion containers
bash scripts/down.sh --clean  # Stop companion containers and remove outputs
```
