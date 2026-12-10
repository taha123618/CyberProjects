# Web Application Security Lab

## Objective
Provide a practical OWASP Top 10 environment for authentication, authorization, injection, XSS, CSRF, SSRF, API, and business-logic testing using intentionally vulnerable applications.

## Architecture
```mermaid
flowchart LR
  Z[OWASP ZAP / Burp Community] -->|127.0.0.1| J[OWASP Juice Shop]
  N[Nuclei / Nikto] --> J
```

## Resources
- Minimum 4 GB RAM and 4 GB disk
- Docker Compose v2
- OWASP ZAP or Burp Suite Community Edition

## Deployment
```sh
bash ../scripts/manage-lab.sh up web-app-security
```

Configure `docker-compose.yml` to use the maintained OWASP Juice Shop image and publish `127.0.0.1:3000:3000` only.

## Exercises
1. Inventory routes and API operations.
2. Test authentication failures and session handling.
3. Test role boundaries using two dummy accounts.
4. Validate XSS, CSRF, injection, SSRF, and business logic with ZAP/Burp.
5. Use SQLMap only for the lab application's documented SQLi challenge.
6. Reproduce each issue, capture a request/response, and identify the source invariant.

## Remediation
- Validate allowlisted URLs for server-side requests.
- Use parameterized queries and typed parsing.
- Escape output based on context.
- Use server-side authorization checks.
- Add CSRF defenses and secure cookie attributes.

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
