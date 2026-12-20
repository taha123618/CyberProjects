# Resource Profiles

Run `make preflight` (`bash scripts/preflight.sh`) first to inspect your host CPU, RAM, free disk, Docker daemon status, and loopback port availability.

| Profile | Host Hardware | Recommended Labs |
|---|---|---|
| **Small** | `4 GB RAM`, `2 CPU`, `15 GB disk` | `suricata-lab`, `zeek-lab`, `honeypot-lab`, `sigma-yara-hunting-lab`, `memory-forensics-lab`, `timeline-forensics-lab`, `velociraptor-lab`, plus all lightweight Docker `Penetration-Testing-Labs` labs and ranges (14 of 16) and offline `wireless-security` |
| **Medium** | `8 GB RAM`, `4 CPU`, `40 GB disk` | Everything in Small plus `Wazuh-labs/{beginner,intermediate,advanced}-lab`, `enterprise-soc-lab`, `elastic-security-lab`, `thehive-cortex-lab`, `misp-lab`, and `ossim-lab` VM (one stack at a time) |
| **Large** | `16–32 GB RAM`, `6–8 CPU`, `100 GB+ disk` | Everything in Medium plus `soc-stack-lab` (all 6 tools together), `security-onion-lab` VM, `active-directory` Vagrant Windows range, and multi-lab Purple-Team tracks |

## Reusable Compose Resource Limit Templates

See [small-limits.yml](small-limits.yml) and [medium-limits.yml](medium-limits.yml) for copyable `mem_limit`, `cpus`, and `pids_limit` patterns you can merge into local `docker-compose.override.yml` files to prevent out-of-memory kills on constrained laptops.
