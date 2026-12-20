# Contributing

Thank you for improving the labs. Keep changes small and safe.

## Before you start

- Use only systems you own or are allowed to test.
- Do not add real credentials, personal data, or public attack targets.
- Keep every service bound to `127.0.0.1` and every lab network `internal: true`.

## Add or change a lab

1. Put the lab under `SOC-Labs/` or `Penetration-Testing-Labs/`.
2. Add `README.md` with objective, architecture, prerequisites, exercises, expected results, troubleshooting, cleanup, and a `References & Further Learning` section.
3. Add `scripts/setup.sh`, `scripts/up.sh`, `scripts/down.sh`, and `scripts/validate.sh`.
4. Pin every image tag. Do not use `latest`.
5. Add the lab to the collection README.

## Validate

```sh
make validate
```

Fix failures before you open a pull request.

## Style

- Write short sentences in simple English.
- Use one clear idea per paragraph.
- Prefer concrete commands over vague advice.
