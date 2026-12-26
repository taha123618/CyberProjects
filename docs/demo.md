# Demo: First Lab Run

This is a short, illustrative walkthrough for starting a small lab and validating it. The commands match this repository; exact tool output depends on your host and Docker version.

## Run the reconnaissance lab

```text
$ cd Penetration-Testing-Labs/reconnaissance-osint
$ bash ../scripts/manage-lab.sh up reconnaissance-osint
[check-compose-safety] PASS
... containers started on 127.0.0.1:15353 and 127.0.0.1:18080

$ bash ../scripts/manage-lab.sh exercise reconnaissance-osint
... runs the lab exercise against the isolated targets

$ bash ../scripts/manage-lab.sh down reconnaissance-osint
... containers and volumes removed
```

## Validate the repository

```sh
make validate     # static checks for all 39 labs
make grade        # 13-check offline self-grader
make list         # list all labs
```

## Manual DNS and port check

While the lab is up:

```sh
dig @127.0.0.1 -p 15353 app.lab.test A
nmap -p 18080 -sV -sC -Pn 127.0.0.1
```

The DNS answer is `127.0.0.1`. The web target is served on port `18080`. Stop the lab when finished.
