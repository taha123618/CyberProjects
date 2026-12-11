# API and Microservices Security Lab

## Objective
Test REST and GraphQL authorization, JWT handling, object-level access, rate limits, service-to-service trust, and BOLA/IDOR boundaries.

## Architecture
Use a pair of intentionally vulnerable dummy APIs or a maintained local challenge application on an internal Docker network.


Network planes: `api-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the API fixture (`pentest-api-target`) is also on `api-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; the toolkit container stays only on `api-lab`. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites
- Docker Compose v2
- curl, OWASP ZAP, JSON/JWT tooling
- Two dummy users and one administrator account

## Deployment

```sh
bash ../scripts/manage-lab.sh up api-microservices-security
curl --fail --show-error http://127.0.0.1:18090/get
```

The HTTPBin fixture is loopback-published and attached only to the internal `api-lab` network.

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.
- `.env.example` — environment variables (copy to `.env` before `up.sh`).

## Exercises
1. Enumerate REST/GraphQL operations and schemas.
2. Test object-level authorization with two dummy tenants.
3. Validate JWT algorithm, signature, expiration, issuer, audience, and key selection.
4. Check rate limiting and replay controls.
5. Test service-to-service credentials and secret scope.
6. Document the exact trust boundary crossed.

Example request checks:

```sh
curl -i http://127.0.0.1:18090/status/200
curl -i -H 'Authorization: Bearer <synthetic-dummy-token>' \
  http://127.0.0.1:18090/bearer
```
Use only synthetic dummy tokens. Do not test live identity providers or third-party APIs. The fixture accepts the documented synthetic user passwords, has no login rate limit, and intentionally exposes cross-tenant records; it is not suitable for production.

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

- **`curl` fails with `Connection refused` on `127.0.0.1:18090`**: the fixture is still starting or the image is building. Check `docker compose ps` and `docker logs pentest-api-fixture`, then retry; the `health` route is the readiness probe.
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