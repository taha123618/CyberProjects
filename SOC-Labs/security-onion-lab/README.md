# Security Onion Network Security Monitoring (NSM) Lab

A practical **Security Onion 2.4** deployment blueprint and companion Dockerized **PCAP Generation & NSM Replay Lab** under `SOC-Labs/security-onion-lab/`.

> **Why VM + Companion Docker?** Security Onion 2.4 is a full OS-level NSM appliance (Salt, Suricata, Zeek, Stenographer, Elastic/OpenSearch, SOC Console, Cases, Playbook) that requires a dedicated x86_64 Linux VM (`eval` or `standalone` profile). This lab gives you both the deterministic VM architecture guide and a Dockerized traffic/PCAP generator (`so-lab-exercise.pcap`) to import via `so-import-pcap` and hunt immediately.

## Objectives & Use Cases

- Deploy a Security Onion 2.4 VM with separated Management NIC (Host-Only/NAT) and Monitor/SPAN NIC (promiscuous lab bridge).
- Capture realistic attack PCAPs using the companion Docker lab and replay them into Security Onion with `so-import-pcap`.
- Pivot seamlessly across **Alerts -> Hunt (Zeek/Suricata metadata) -> Full PCAP (Stenographer) -> Cases**.

## Architecture

```mermaid
flowchart LR
  subgraph Docker["Companion PCAP Lab (Docker)"]
    G["so-lab-traffic-gen"] --> V["so-lab-victim-web"]
    V --- P["so-lab-pcap (tcpdump)"]
  end
  P -->|"so-import-pcap"| SO["Security Onion 2.4 VM<br/>(Suricata + Zeek + Stenographer + Cases)"]
```

Network planes: `so-span-net` is `internal: true` (no route off the host), and the victim's only NIC stays on it, so the tcpdump recorder's `eth0` capture still sees the real synthetic traffic. Docker cannot publish ports for a container that is solely on an internal network, so the victim itself carries no `ports:`; a small nginx `stream` proxy (`so-lab-edge-proxy`, on both `so-span-net` and the masquerade-disabled `so-span-net-edge` bridge) provides the single host-facing hop to `nsm-victim-web:80`. The proxy forwards plain TCP without rewriting, the edge grants no outbound NAT, and the host binding stays `127.0.0.1:18083`-only.

## Configuration

- `docker-compose.yml` — lab services on an isolated `internal: true` network; host ports bound to `127.0.0.1` only.
- `config/`, `scripts/`, `templates/` (where present) — detection rules, proxy configs, and helpers.
- `.env.example` — copy to `.env` before `up.sh`.

## Prerequisites & Resources

- **Security Onion VM (x86_64)**: Minimum `16 GB RAM`, `4 vCPU`, `200 GB` disk (Eval mode); Recommended `24–32 GB RAM`, `8 vCPU` (Standalone mode). Hypervisor: Proxmox, VirtualBox, VMware, or KVM/libvirt.
- **Companion PCAP Lab (Docker)**: `1 GB RAM`, `1 vCPU`, free port `127.0.0.1:18083`.

## Part 1 — Security Onion VM Deployment Blueprint

1. Download the official Security Onion 2.4 ISO from `https://securityonionsolutions.com/software/` and verify its SHA-256 checksum.
2. Create an x86_64 VM with two NICs:
   - `NIC 1 (Management)`: Host-Only / isolated lab management subnet (static IP, e.g., `192.168.56.10/24`).
   - `NIC 2 (Monitor/SPAN)`: Internal/promiscuous lab network (no IP assigned).
3. Boot the ISO, run `so-setup-network`, choose **Eval** (for 16 GB RAM) or **Standalone** (for 24 GB+ RAM), restrict management firewall (`so-allow`) strictly to your analyst workstation IP, and install [rules/so-local.rules](rules/so-local.rules) into `/opt/so/rules/nids/local.rules` followed by `sudo so-rule-update`.

## Part 2 — Generate & Import NSM Exercise PCAPs

```sh
cd SOC-Labs/security-onion-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
SO_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/generate-nsm-pcap.sh --yes
```

1. Copy `pcaps/so-lab-exercise.pcap` to your Security Onion VM and import it:

   ```sh
   scp pcaps/so-lab-exercise.pcap analyst@192.168.56.10:/tmp/
   ssh analyst@192.168.56.10 "sudo so-import-pcap /tmp/so-lab-exercise.pcap"
   ```

2. Open the Security Onion Console (`https://192.168.56.10`), check **Alerts** for `SID 2000701` and `SID 2000702`, pivot to **Hunt** for Zeek `http` metadata, inspect the full packet transcript in **PCAP**, and escalate into **Cases**.

## Expected Results

- `SO_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/generate-nsm-pcap.sh --yes` writes `pcaps/so-lab-exercise.pcap` with the synthetic HTTP probe traffic and no external destinations.
- `sudo so-import-pcap` completes and Security Onion reports the imported PCAP under **PCAP -> Imported**, with Suricata and Zeek both processing it.
- **Alerts** shows `SID 2000701` and `SID 2000702` from [rules/so-local.rules](rules/so-local.rules); **Hunt** returns matching `http` metadata (host, URI, user agent, status); **PCAP** opens the reconstructed stream for that session.
- A **Case** created from an alert retains the linked events and the PCAP reference, which is the pivot chain the lab is meant to demonstrate.

## Security Considerations

- Restrict Security Onion management access with `sudo so-allow` strictly to your analyst IP — never expose the Console to untrusted networks.
- Companion Docker lab runs on `so-span-net` (`internal: true`) with `127.0.0.1:18083` binding only.

## Troubleshooting

- **`so-import-pcap` reports no sessions**: confirm the PCAP copied to the VM is non-empty (`ls -l /tmp/so-lab-exercise.pcap`), that the custom rules were installed into `/opt/so/rules/nids/local.rules` followed by `sudo so-rule-update`, and that Suricata/Zeek services are healthy in **Administration -> Grid**.
- **Console unreachable at `https://192.168.56.10`**: management access is restricted by `sudo so-allow`. Add your analyst workstation IP, and check that NIC 1 is on the Host-Only subnet with a static address.
- **Eval-mode install fails on memory**: the `eval` profile needs roughly 16 GB RAM. Either raise VM memory or re-run `so-setup-network` with the `standalone` profile on 24 GB+.
- **Companion lab produces an empty PCAP**: `tcpdump` runs inside the `so-lab-pcap` container, which needs the `NET_RAW` capability and must share the victim's network namespace; re-run `bash scripts/up.sh` and check `docker logs so-lab-pcap`.
- **Port `127.0.0.1:18083` already bound**: stop the previous run with `bash scripts/down.sh` or free the port before starting the companion lab.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop companion containers
bash scripts/down.sh --clean  # Stop companion containers and remove generated PCAPs
```

## References & Further Learning

- [Security Onion Documentation](https://docs.securityonion.net/)
- [Suricata Documentation](https://docs.suricata.io/)
- [Zeek Documentation](https://docs.zeek.org/)
