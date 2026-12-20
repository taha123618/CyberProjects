# Digital Forensics and Incident Response Lab

## Objective

Practice evidence acquisition, preservation, host and memory analysis, timeline reconstruction, containment, eradication, and reporting using synthetic incidents.

## Architecture

An isolated evidence host contains lab artifacts. Velociraptor or a maintained forensic workstation collects data; synthetic logs and memory evidence feed an investigation timeline.

```mermaid
flowchart LR
  A["Analyst Host<br/>(127.0.0.1:18093)"] -->|"dfir-lab-edge (no NAT)"| E["pentest-dfir-app<br/>(Evidence Target)"]
  E -->|"docker cp + SHA-256"| T["scripts/build_timeline.py<br/>(evidence/timeline.csv)"]
  S["samples/incident-events.jsonl"] --> T
```

Network planes: `dfir-lab` is `internal: true` (no route off the host and no outbound NAT), where the lab traffic and internal-only clients live. Docker cannot publish ports for a container that is solely on an internal network, so the evidence host (`pentest-dfir-app`) is also on `dfir-lab-edge`, a second `bridge` with `com.docker.network.bridge.enable_ip_masquerade: "false"`, purely so its loopback port is published; no other service joins the edge. The edge grants no outbound NAT, host bindings stay `127.0.0.1`-only, and nothing else is reachable from outside the analyst host.

## Prerequisites

- Docker or VM-based Linux endpoint
- Velociraptor for live triage
- Maintained disk/timeline/memory tools appropriate to the evidence type
- Minimum 8 GB RAM

## Deployment

```sh
bash ../scripts/manage-lab.sh up digital-forensics-incident-response
curl --fail --show-error http://127.0.0.1:18093/
docker exec pentest-dfir-app sh -lc 'date -u; ps; cat /proc/1/cmdline'
```

## Configuration

- `docker-compose.yml` — lab services, isolated `internal: true` network, loopback-bound ports.
- `templates/`, `wordlists/`, `config/` (where present) — exercise inputs and target data.

## Exercises

1. Establish evidence scope and chain-of-custody metadata.
2. Acquire volatile and persistent host artifacts.
3. Hash and preserve evidence copies.
4. Correlate process, network, authentication, file, and cron/timeline data.
5. Reconstruct the synthetic incident.
6. Record containment, eradication, recovery, and lessons learned.

## Expected Results

An evidence inventory, timeline, findings matrix, and incident report with artifact hashes.

## Remediation

Improve logging coverage, alert on persistence mechanisms, rotate affected credentials, isolate hosts, and use immutable evidence storage.

## Security Considerations

- Acquire evidence strictly from isolated lab containers or systems you are explicitly authorized to investigate.
- Hash all collected artifacts immediately upon acquisition (`sha256sum` / `shasum -a 256`) and never execute untrusted collected binaries on the analyst host.

## Cleanup

Delete volatile copies and reset the lab endpoint; retain only synthetic, hashed evidence required for reporting.

## Troubleshooting

- **`docker exec pentest-dfir-app` fails**: the evidence host is the `evidence-app` service (`pentest-dfir-app`). Confirm it is running with `docker compose ps` and start the lab if needed.
- **`build_timeline.py` raises `invalid event`**: every line in `samples/incident-events.jsonl` must be valid JSON with `timestamp`, `host`, `source`, and `event`. The error message names the exact file and line.
- **`shasum: command not found` on Linux**: the exercise script uses `shasum` for portability with macOS. Install it or substitute `sha256sum` for the same evidence hashes.
- **`docker cp` cannot find `marker.txt`**: the file is created inside `/tmp/lab-evidence` by the exercise script; re-run the script rather than copying the path manually.
- **Timeline is empty or one-sided**: `timeline.csv` is written to `evidence/` (gitignored). Check that the sample file was not replaced with an empty one, and that timestamps sort as UTC ISO-8601 strings.
- **Linux host refuses the loopback port `18093`**: free the port or stop the previous run with `bash ../scripts/manage-lab.sh down digital-forensics-incident-response`.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up digital-forensics-incident-response
bash ../scripts/manage-lab.sh exercise digital-forensics-incident-response
bash ../scripts/manage-lab.sh down digital-forensics-incident-response
```

## References & Further Learning

- [NIST SP 800-86: Guide to Integrating Forensic Techniques](https://csrc.nist.gov/pubs/sp/800/86/final)
- [Volatility 3](https://github.com/volatilityfoundation/volatility3)
- [Velociraptor Documentation](https://docs.velociraptor.app/)
