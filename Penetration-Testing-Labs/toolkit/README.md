# Shared Offensive Toolkit Image

A single, reproducible container image that supplies the real scanners used by the root-level penetration-testing labs. It replaces "tool mentioned in a README" with a tool that an exercise actually executes.

The image is pinned: Alpine `3.21`, Nuclei `3.11.1`, Gobuster `3.8.2`, SQLMap `1.10.12` (plus Nmap, dig, Nikto, FFuf, OpenSSL, jq, curl and Python from Alpine's pinned package set). The Nuclei and Gobuster downloads are verified against SHA-256 checksums during the build.

## Build once

```sh
cd Penetration-Testing-Labs/toolkit
docker build -t pentest-toolkit:local .
```

Lab Compose files also declare a `build` context, so `docker compose up` builds the image automatically if it is missing. The build needs network access only at build time; every exercise itself targets local lab containers.

To build for another CPU type:

```sh
docker buildx build --platform linux/amd64 -t pentest-toolkit:local .
docker buildx build --platform linux/arm64 -t pentest-toolkit:local .
```

The Dockerfile picks the correct Nuclei and Gobuster files and checks the matching SHA-256 hash for each CPU type.

The image runs as the unprivileged `lab` user with `HOME=/tmp`. Lab services mount a writable tmpfs at `/tmp` and a read-only root filesystem, so scanners that cache config or scraper data under `$HOME` (FFuf, Nuclei) work without weakening the container. Evidence is written through the dedicated `./evidence:/lab/evidence` mount.

## Reuse in a lab

A lab adds the toolkit as a service and the exercise runs tools through Compose so they share the lab's internal network:

```yaml
  toolkit:
    image: pentest-toolkit:local
    build:
      context: ../toolkit
    volumes:
      - .:/lab:ro
      - ./evidence:/lab/evidence
    networks: [lab-net]
    security_opt: [no-new-privileges:true]
    cap_drop: [ALL]
    read_only: true
    tmpfs: [/tmp]
```

```sh
docker compose -f Penetration-Testing-Labs/<lab>/docker-compose.yml run --rm toolkit \
  nmap -sV -sC <target-service>
```

## Tools

| Tool | Version source | Typical lab use |
|---|---|---|
| Nmap | Alpine `3.21` package | Port/service/NSE discovery in recon and network labs |
| dig / host | Alpine `bind-tools` | Authoritative lab DNS queries and subdomain validation |
| Nuclei | `3.11.1` (checksum-verified) | Custom template detection against local targets |
| Gobuster | `3.8.2` (checksum-verified) | DNS and HTTP wordlist enumeration |
| FFuf | Alpine `3.21` package | Fast local directory/parameter discovery |
| Nikto | Alpine `3.21` package | Web-server misconfiguration checks |
| SQLMap | `1.10.12` (PyPI) | Controlled SQL injection against a dedicated synthetic target |
| OpenSSL / curl / jq | Alpine `3.21` packages | TLS inspection, request validation, evidence formatting |

Complementary official images are used where they are the upstream distribution channel: OWASP ZAP (`zaproxy/zap-stable:2.17.1`), Trivy (`aquasec/trivy:0.77.0`) and Checkov (`bridgecrew/checkov:3.4.14`).

## Troubleshooting Checklist

- **Build fails on checksum**: confirm the release asset matches the pinned version.
- **Unknown architecture**: build with `--platform linux/amd64` or `linux/arm64`.
- **Scanner cannot write config**: confirm `/tmp` is a writable tmpfs and `HOME=/tmp`.
- **Download blocked**: the build needs network access. Run it once, then use the cached image.
- **Permission denied on evidence**: confirm `./evidence` exists and is writable.

## Safety

The toolkit is never exposed on a host port and every lab network is `internal: true`. Use it only against lab targets on that network. Evidence is written to the lab's gitignored `evidence/` directory.
