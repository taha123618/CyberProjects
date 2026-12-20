# API and Microservices Security Lab

## Objective

Test REST and GraphQL authorization, JWT handling, object-level access, rate limits, service-to-service trust, and BOLA/IDOR boundaries.

## Architecture

```mermaid
flowchart LR
  T["toolkit (nmap, ffuf, Nuclei, curl)"] -->|"api-lab (internal)"| A["pentest-api-target\nFlask REST + GraphQL fixture"]
  H["Analyst browser / curl"] -->|"127.0.0.1:18090"| A
```

The target is the locally built Flask application in `app.py`. It issues synthetic HS256 JWTs from `/login`, exposes deliberately broken object- and tenant-level authorization on `/api/users/*` and `/api/tenants/*`, and offers a small `/graphql` profile query. All identities and secrets are synthetic lab values.

Network planes: `api-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the API fixture (`pentest-api-target`) is also on `api-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; the toolkit container stays only on `api-lab`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Docker Compose v2
- `curl`, OWASP ZAP, JSON/JWT tooling (or the bundled `toolkit` service)
- Synthetic accounts `alice`, `bob`, and `admin` are provided by the fixture; no external identity provider is used

## Resources

- Minimum: 2 GB RAM, 2 GB disk, 2 vCPU
- Recommended: 4 GB RAM, 5 GB disk, 4 vCPU
- Linux, macOS, or Windows with Docker Desktop; no host Python required (the app runs in its container)

## Deployment

```sh
bash ../scripts/manage-lab.sh up api-microservices-security
curl --fail --show-error http://127.0.0.1:18090/health
```

The Flask fixture (`pentest-api-target`) is loopback-published on `127.0.0.1:18090`. Its readiness probe is `GET /health`, which returns `{"status":"ok"}`.

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.

## Exercises

1. Enumerate REST/GraphQL operations and schemas.
2. Test object-level authorization with two dummy tenants.
3. Validate JWT algorithm, signature, expiration, issuer, audience, and key selection.
4. Check rate limiting and replay controls.
5. Test service-to-service credentials and secret scope.
6. Document the exact trust boundary crossed.

Example request checks (all targets are the local fixture):

```sh
# Obtain a synthetic JWT for the alpha-tenant user alice.
TOKEN="$(curl --fail --silent --show-error \
  -H 'Content-Type: application/json' \
  -d '{"username":"alice","password":"alice-lab-password"}' \
  http://127.0.0.1:18090/login | python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])')"

# IDOR: alice reads bob's beta-tenant object.
curl -i -H "Authorization: Bearer $TOKEN" http://127.0.0.1:18090/api/users/202

# BOLA: alice reads the beta tenant's orders.
curl -i -H "Authorization: Bearer $TOKEN" http://127.0.0.1:18090/api/tenants/beta/orders

# GraphQL: profile query with the same bearer token.
curl -i -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"query":"profile"}' http://127.0.0.1:18090/graphql
```

Use only the synthetic accounts and tokens issued by this fixture. Do not test live identity providers or third-party APIs. The fixture accepts the documented synthetic user passwords (`alice-lab-password`, `bob-lab-password`, `admin-lab-password`), has no login rate limit, and intentionally exposes cross-tenant records; it is not suitable for production. The automated exercise (`scripts/exercise.sh`) reproduces these checks and saves evidence under `evidence/`.

## Expected Results

Confirmed authorization failures, token weaknesses, missing quotas, and replay findings with request/response evidence.

## Remediation

Enforce server-side authorization on every object, reject unsigned or mismatched JWT claims, short-lived scoped tokens, replay-safe identifiers, per-principal rate limiting, and workload identity.

## Cleanup

```sh
bash ../scripts/manage-lab.sh down api-microservices-security
```

Delete JWT fixtures and test users.

## Troubleshooting

- **`curl` fails with `Connection refused` on `127.0.0.1:18090`**: the fixture is still starting or the image is building. Check `docker compose ps` and `docker logs pentest-api-target`, then retry; `GET /health` is the readiness probe.
- **Port `18090` already bound**: stop the previous run (`bash ../scripts/manage-lab.sh down api-microservices-security`) or free the port before restarting.
- **`/login` returns `401`**: only the documented synthetic users (`alice`, `bob`, `admin`) with the fixture's lab passwords are accepted. Copy the returned `access_token` into the `Authorization: Bearer` header.
- **`/api/users/*` returns `401 invalid or missing token`**: the route requires a token from `/login`; this is the intended baseline. The authorization weakness appears with a *valid* token of the wrong tenant, not without a token.
- **GraphQL tests return `415`/`400`**: `POST /graphql` expects `Content-Type: application/json` and a valid bearer token, exactly like the REST routes.
- **`validate-pentest-labs.sh` skips the API tests**: Flask is not installed on the host. Install the pinned `requirements.txt` to run the unit tests, or run them inside the container.
- **`manage-lab.sh` refuses to start the lab**: it enforces loopback-only bindings and an internal network. Restore the original `ports`/`networks` blocks rather than editing them to `0.0.0.0`.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up api-microservices-security
bash ../scripts/manage-lab.sh exercise api-microservices-security
bash ../scripts/manage-lab.sh down api-microservices-security
```

The fixture issues synthetic JWTs for `alice`, `bob`, and `admin`. The `/api/users/*` and `/api/tenants/*` routes intentionally demonstrate broken object and tenant authorization; only use them locally. Automated unit tests assert that invalid credentials/signatures are rejected and that the deliberately vulnerable cross-tenant cases are observable.

## References & Further Learning

- [OWASP API Security Top 10 (2023)](https://owasp.org/API-Security/editions/2023/en/0x11-t10/)
- [OWASP Web Security Testing Guide](https://owasp.org/www-project-web-security-testing-guide/)
- [JWT Best Current Practices (RFC 8725)](https://datatracker.ietf.org/doc/html/rfc8725)
- [OWASP ZAP Documentation](https://www.zaproxy.org/docs/)
