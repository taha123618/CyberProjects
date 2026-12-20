# Secrets Scanning Lab (Gitleaks-Style)

A lightweight, offline **secrets scanning** lab under `Penetration-Testing-Labs/secrets-scanning-lab/`. Teaches how to detect leaked credentials and tokens in source code, configuration, and logs using high-signal regular expressions, and how to remediate them before they reach production.

## Objectives & Use Cases

- Detect leaked AWS keys, GitHub tokens, Slack tokens, JWTs, private-key headers, hard-coded passwords, and API keys.
- Practice triage: distinguishing real secrets from false positives.
- Learn remediation: environment variables, secret managers, pre-commit hooks, and rotation.

## Architecture

```mermaid
flowchart LR
  A["Leaky sample repo\n(synthetic secrets)"] --> S["Offline scanner\n(scripts/scan.py)"]
  S --> R["JSON report\n(output/)"]
  C["Clean sample repo\n(env-based config)"] --> S
  S --> R2["Zero findings report"]
```

Network planes: the container runs on an `internal: true` bridge with **zero published host ports**. All scanning is offline.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2 (optional; scanner runs with host Python 3)
- Python 3.10+
- Minimum: 1 GB RAM, 1 CPU, 1 GB disk
- No host ports required.

## Installation & Quick Start

```sh
cd Penetration-Testing-Labs/secrets-scanning-lab
bash scripts/validate.sh
python3 scripts/scan.py samples/leaky
python3 scripts/scan.py samples/clean
```

## Configuration

- `scripts/scan.py` — regex-based scanner and report writer.
- `samples/leaky/` — synthetic files containing planted secrets (for detection practice).
- `samples/clean/` — files using environment variables (should produce zero findings).

## Exercises & Expected Results

1. Run `python3 scripts/scan.py samples/leaky` and confirm at least 4 distinct secret types are reported.
2. Run `python3 scripts/scan.py samples/clean` and confirm `FINDINGS: 0`.
3. Add a new pattern to `PATTERNS` in `scripts/scan.py` (e.g., a Stripe key `sk_live_...`) and a matching sample, then re-run.
4. Fix `samples/leaky/config.py` to read from environment variables and re-scan to confirm zero findings.

## Troubleshooting

- **No findings on leaky set**: check that sample files exist and patterns match; run with `--out` to inspect the JSON report.
- **False positives**: tighten the regex or add an allowlist for known-safe values.
- **Docker compose config fails**: ensure `.env.example` is present and YAML uses spaces, not tabs.
- **Secret-hygiene CI failure**: never commit real secrets; use synthetic values shorter than the CI threshold where possible.

## Security Considerations

- All secrets in `samples/leaky/` are synthetic and non-functional.
- Never commit real credentials; use environment variables or a secret manager.
- The scanner is a teaching aid, not a replacement for maintained tools such as gitleaks or trufflehog.

## Resource Requirements

- **Minimum**: 1 GB RAM, 1 CPU, 1 GB disk
- **Recommended**: 2 GB RAM, 2 CPU, 2 GB disk

## Cleanup

No containers persist. Remove generated reports under `output/` if desired.

## References & Further Learning

- [gitleaks](https://github.com/gitleaks/gitleaks)
- [trufflehog](https://github.com/trufflesecurity/trufflehog)
- [OWASP Secrets Management Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)
- [MITRE ATT&CK](https://attack.mitre.org/)
