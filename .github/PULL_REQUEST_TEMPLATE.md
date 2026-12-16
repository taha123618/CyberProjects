# Pull Request

## Summary

Describe what was added or changed.

## Security & Quality Checklist

- [ ] All published ports bind strictly to `127.0.0.1` and are documented in `docs/ports.md`.
- [ ] All Docker Compose and Dockerfile image references use pinned versions or `@sha256:` digests (no `:latest`).
- [ ] No real secrets, `.env` files, private keys, or live engagement outputs are included.
- [ ] Offensive/simulation scripts require explicit authorization flags and target isolated fixtures only.
- [ ] `make validate` passes locally with exit code `0`.
- [ ] `make grade` passes locally with `0` failures.
- [ ] Documentation links and READMEs (`Architecture`, `Prerequisites`, `Security Considerations`, `Troubleshooting`, `Cleanup`) are updated.
