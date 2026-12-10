# Digital Forensics and Incident Response Lab

## Objective
Practice evidence acquisition, preservation, host and memory analysis, timeline reconstruction, containment, eradication, and reporting using synthetic incidents.

## Architecture
An isolated evidence host contains lab artifacts. Velociraptor or a maintained forensic workstation collects data; synthetic logs and memory evidence feed an investigation timeline.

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

## Cleanup
Delete volatile copies and reset the lab endpoint; retain only synthetic, hashed evidence required for reporting.

## Exercise Entrypoint

```sh
bash ../scripts/manage-lab.sh up digital-forensics-incident-response
bash ../scripts/manage-lab.sh exercise digital-forensics-incident-response
bash ../scripts/manage-lab.sh down digital-forensics-incident-response
```
