# API and Microservices Security Lab

## Objective
Test REST and GraphQL authorization, JWT handling, object-level access, rate limits, service-to-service trust, and BOLA/IDOR boundaries.

## Architecture
Use a pair of intentionally vulnerable dummy APIs or a maintained local challenge application on an internal Docker network.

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

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up api-microservices-security
bash ../scripts/manage-lab.sh exercise api-microservices-security
bash ../scripts/manage-lab.sh down api-microservices-security
```

The fixture issues synthetic JWTs for `alice`, `bob`, and `admin`. The `/api/users/*` and `/api/tenants/*` routes intentionally demonstrate broken object and tenant authorization; only use them locally. Automated unit tests assert that invalid credentials/signatures are rejected and that the deliberately vulnerable cross-tenant cases are observable.
