# Web Application Security Lab

## Objective

Provide a practical OWASP Top 10 environment for authentication, authorization, injection, XSS, CSRF, SSRF, API, and business-logic testing using intentionally vulnerable applications.

## Architecture

```mermaid
flowchart LR
  Z[OWASP ZAP / Burp Community] -->|127.0.0.1| J[OWASP Juice Shop]
  N[Nuclei / Nikto] --> J
```

Network planes: `web-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so Juice Shop and the SQLi target are also on `web-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; the toolkit and ZAP containers stay only on `web-lab`, so ZAP keeps scanning the internal service names. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Docker Engine / Docker Desktop with Compose v2, `python3`
- Free loopback ports as listed in `docker-compose.yml`

## Resources

- Minimum 4 GB RAM and 4 GB disk
- Docker Compose v2
- OWASP ZAP or Burp Suite Community Edition

## Deployment

```sh
bash ../scripts/manage-lab.sh up web-app-security
```

The Compose file is preconfigured: OWASP Juice Shop `v20.5.0` on `127.0.0.1:3000`, the bundled SQLi target on `127.0.0.1:5001`, a read-only toolkit container, and a ZAP container, all on the internal `web-lab` network, with the two targets also dual-homed on the masquerade-disabled `web-lab-edge` bridge so their loopback ports publish (see Network planes below).

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.

## Exercises

1. Inventory routes and API operations.
2. Test authentication failures and session handling.
3. Test role boundaries using two dummy accounts.
4. Validate XSS, CSRF, injection, SSRF, and business logic with ZAP/Burp.
5. Use SQLMap only for the lab application's documented SQLi challenge.
6. Reproduce each issue, capture a request/response, and identify the source invariant.

## Expected Results

- OWASP Juice Shop answers at `http://127.0.0.1:3000` and its REST/GraphQL endpoints are enumerable through ZAP or Burp Community.
- The bundled SQLi target answers at `http://127.0.0.1:5001/item?id=1` with `Lab Widget`; a quote in `id` returns a SQLite error, which is the deliberate injection point for the SQLMap exercise.
- ZAP or Burp records request/response pairs for each tested class (authentication, access control, XSS, CSRF, injection, SSRF, business logic), and you can name the failing server-side invariant for each finding.
- SQLMap run **only** against the local target reproduces the injection and dumps the synthetic `items` table.
- Evidence captured under `evidence/` (gitignored) is sufficient to re-test the same request after a fix.

## Remediation

- Validate allowlisted URLs for server-side requests.
- Use parameterized queries and typed parsing.
- Escape output based on context.
- Use server-side authorization checks.
- Add CSRF defenses and secure cookie attributes.

## Troubleshooting

- **Juice Shop image pull is slow or fails**: it is a large Node image and needs internet on first `up`. Pre-pull `bkimminich/juice-shop:v20.5.0` once, then start the lab offline.
- **Port `3000` or `5001` already bound**: stop the previous run with `bash ../scripts/manage-lab.sh down web-app-security` before restarting.
- **`/item?id=1` returns a 500 instead of an item**: that is the expected behaviour for `id=1` only when the query is malformed; a normal value returns `Lab Widget`. A 500 on a benign request means the target container is not healthy.
- **ZAP cannot reach the targets**: `web-lab` is `internal: true`, so ZAP must run inside the Compose network and target `juice-shop:3000` / `sqli-target:5000`, not the host loopback ports.
- **Toolkit container cannot write evidence**: `.:/lab` is mounted read-only on purpose; only `./evidence` is writable. Write results there.
- **SQLMap cannot write output**: `sqli-target` and the toolkit run with a read-only root filesystem. Pass `--output-dir /lab/evidence` so results land on the writable mount.

## Cleanup

```sh
bash ../scripts/manage-lab.sh down web-app-security
```

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up web-app-security
bash ../scripts/manage-lab.sh exercise web-app-security
bash ../scripts/manage-lab.sh down web-app-security
```

## References & Further Learning

- [OWASP Web Security Testing Guide](https://owasp.org/www-project-web-security-testing-guide/)
- [OWASP ZAP Documentation](https://www.zaproxy.org/docs/)
- [PortSwigger Web Security Academy](https://portswigger.net/web-security)
- [Burp Suite Documentation](https://portswigger.net/burp/documentation)
