# IOC Hunting Lab

Offline IOC (Indicator of Compromise) hunting exercise. Scan log files against a threat-intel feed and identify malicious activity.

## Architecture

- `config/iocs.txt` threat-intel feed (IPs, domains, URLs, hashes, user agents).
- `scripts/scan.py` offline scanner (no network access).
- `samples/` clean and malicious log samples.

## Prerequisites

- Python 3.10+
- Docker (optional, for compose validation)

## Troubleshooting

- If `docker compose config` fails, check Docker is running.
- If no hits appear, verify the IOC feed path and log encoding.

## References

- MITRE ATT&CK T1071 (Application Layer Protocol)
- NIST SP 800-61 Incident Handling Guide
