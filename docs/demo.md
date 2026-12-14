# Demo: First Lab Run

This is a sample transcript of starting a lab and running a smoke check.

```text
$ cd Penetration-Testing-Labs/01-recon-osint-lab
$ bash scripts/up.sh
Starting lab...
Lab ready.

$ bash scripts/validate.sh
PASS compose syntax
PASS loopback bindings
PASS secrets hygiene

$ docker compose run --rm toolkit nmap -sV target
PORT   STATE SERVICE VERSION
80/tcp open  http    nginx 1.25
```

Replace the commands above with the real commands for the lab you choose.
