# Safe Usage Policy and Legal Disclaimer

## Authorized Local Use Only

Every laboratory environment, configuration file, detection rule, and assessment script in **CyberProjects** is provided strictly for **authorized cybersecurity education, defensive detection engineering, and controlled local testing**.

- Run offensive and defensive exercises **exclusively** against local containers bound to `127.0.0.1`, isolated Docker networks (`internal: true` / `enable_ip_masquerade: false`), Host-Only VM subnets (`192.168.56.0/24`, `192.168.57.0/24`), or infrastructure you explicitly own and have written authorization to test.
- **Never** point scanners, credential auditing tools, or traffic replay scripts at third-party websites, corporate networks, cloud accounts, or public IP addresses without explicit written permission.
- **Never** expose intentionally vulnerable training applications (OWASP Juice Shop, DVWA, WebGoat, synthetic API/SQLi targets, or honeypots) to `0.0.0.0`, LAN interfaces, or the public Internet.

## Built-In Safety Guardrails

1. **Loopback-Only Publishing:** All host port mappings across `SOC-Labs/`, `Penetration-Testing-Labs/`, and `pentest-labs/` bind strictly to `127.0.0.1` and are checked automatically by `scripts/check-ports-and-pinning.py` and `Penetration-Testing-Labs/scripts/check-compose-safety.py`.
2. **No Real Malware or Production Exploits:** All training artifacts are benign synthetic fixtures or official open-source OWASP/educational images. Sample IOCs use RFC 5737 documentation IP ranges (`198.51.100.0/24`, `203.0.113.0/24`).
3. **Credential Hygiene:** Lab setup scripts generate per-installation random secrets into gitignored `mode 600` `.env` files. Never reuse personal or production passwords in lab environments.
4. **Explicit Authorization Environment Flags:** Attack simulation scripts fail closed unless the operator sets explicit confirmation variables (for example `SURICATA_LAB_AUTHORIZED=I_OWN_THIS_LAB`).

## Legal Disclaimer

The maintainers and contributors of this repository are not responsible for misuse, unauthorized access, service disruption, or legal consequences resulting from running any tool or technique outside an authorized, isolated environment. You are solely responsible for complying with all applicable local, national, and international laws and organizational policies.
