# Password Security Lab

## Objective

Study password hashing, weak credential policies, offline auditing, and password storage weaknesses using synthetic accounts and purpose-built hashes.

## Architecture

```mermaid
flowchart LR
  subgraph host["Analyst host (trusted)"]
    M["scripts/manage-lab.sh"]
    WL["wordlist.txt\n(synthetic)"]
    OUT["Recovered plaintext\nand audit notes"]
  end
  subgraph net["password-lab (internal: true, no host ports)"]
    T["pentest-password-tools\njohn + hashcat\ncap_drop: ALL"]
    H["lab-hashes.txt\nraw MD5 of 'password'\nmounted read-only"]
  end
  M -->|"docker exec"| T
  H -->|"read-only mount /lab"| T
  WL -->|"fed into cracking run"| T
  T -->|"john --format=Raw-MD5\nhashcat -m 0"| OUT
```

The tool container has **no published port** and no outbound path: the `password-lab` bridge is `internal: true`. Hashes and wordlists are bind-mounted read-only at `/lab`, so a cracking run cannot modify the fixtures, and the recovered plaintext is surfaced only in the analyst's terminal.

## Prerequisites

- Docker or a local Linux workstation
- John the Ripper and Hashcat from maintained packages
- Synthetic hash corpus and disposable test accounts

## Deployment

```sh
bash ../scripts/manage-lab.sh up password-security
bash ../scripts/manage-lab.sh exercise password-security
```

The service has no host port and is attached only to an internal network. It is used for synthetic hash auditing and stores no real credentials.
The fixture is a single synthetic raw-MD5 hash for `password`; the same raw hash format works with John the Ripper (`Raw-MD5`) and Hashcat (`-m 0`). Hashcat uses the CPU OpenCL implementation in the container.

## Workflow

```sh
# Never substitute real credential data
john --format=Raw-MD5 --wordlist=wordlist.txt lab-hashes.txt
hashcat -m 0 -a 0 lab-hashes.txt wordlist.txt
```

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.

## Exercises

1. Compare unsalted MD5/SHA and modern salted password hashes.
2. Measure the impact of weak, reused, and predictable lab passwords.
3. Audit policy and account lockout behavior with authorized test users.
4. Verify MFA is required for privileged accounts.
5. Demonstrate remediation with Argon2id/bcrypt/scrypt and unique salts.

## Expected Results

A credential-strength matrix, storage finding, and password-policy remediation plan.

## Security and Cleanup

Never use real credentials or password dumps. Delete synthetic hashes and wordlist outputs after the exercise.

## Troubleshooting

- **`john`/`hashcat` are not installed on the host**: you do not need them. The exercise runs both tools inside `pentest-password-tools`; host installs are optional.
- **Hashcat reports `No devices found` or an OpenCL error**: the container uses the CPU OpenCL implementation and some Docker Desktop/macOS setups lack it. Use the `john` step, which has no OpenCL dependency, or install CPU OpenCL for the container runtime.
- **`No password hashes loaded`**: the hash file is mounted read-only at `/lab/lab-hashes.txt`. Point the tools at that path (as the exercise does), not at a host path.
- **Recovered plaintext does not match expectations**: the fixture is a single raw-MD5 hash of the wordlist entry `password`; use `--format=Raw-MD5` for John and `-m 0` for Hashcat, with `wordlist.txt` as the only wordlist.
- **Hashcat finds nothing on a second run**: the potfile lives at `/tmp` inside the container and is reset when the container is recreated. That is intentional, so the crack is reproducible.
- **Windows line endings in a custom wordlist**: convert with `dos2unix` or `tr -d '\r'`; a trailing `\r` prevents a match.
- **No host port is published by design**: the container is on an `internal: true` network. Use `docker exec` or the manager's exercise entrypoint rather than connecting over the network.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up password-security
bash ../scripts/manage-lab.sh exercise password-security
bash ../scripts/manage-lab.sh down password-security
```

## References & Further Learning

- [John the Ripper](https://www.openwall.com/john/)
- [Hashcat](https://hashcat.net/hashcat/)
- [NIST SP 800-63B Digital Identity Guidelines](https://pages.nist.gov/800-63-3/sp800-63b.html)
- [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)
