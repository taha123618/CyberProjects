# Sigma & YARA Detection Engineering & Threat Hunting Lab

A lightweight, containerized **Detection Engineering & Threat Hunting** lab under `SOC-Labs/sigma-yara-hunting-lab/` using **Sigma** (vendor-agnostic SIEM detection rules) and **YARA** (artifact & malware-pattern scanning) against safe synthetic fixtures.

## Objectives & Use Cases

- Author portable Sigma YAML rules (`rules/sigma/`) mapped across the MITRE ATT&CK Kill Chain (`T1059.001`, `T1059.004`, `T1070.004`, `T1562.001`, `T1021.004`, `T1048`) and test them against ECS/Sysmon JSON telemetry (`scripts/run-hunt.py`).
- Author YARA binary/text detection rules (`rules/yara/lab_threats.yar`) and run scans inside an isolated, read-only, non-root (`UID 10001`) container.
- Bridge detection engineering across [elastic-security-lab](../elastic-security-lab/README.md), [Wazuh-labs](../Wazuh-labs/README.md), and [velociraptor-lab](../velociraptor-lab/README.md).

## Architecture

```mermaid
flowchart LR
  S["rules/sigma/*.yml<br/>(Sigma Rules)"] --> H["scripts/run-hunt.py<br/>(Rule Evaluator)"]
  E["samples/sample-events.jsonl"] --> H
  Y["rules/yara/lab_threats.yar"] --> C["sigma-yara-hunter<br/>(Non-Root YARA Container)"]
  F["samples/generated/*.txt<br/>(Benign Fixtures)"] --> C
```

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2 (for YARA container) and `python3` (for offline Sigma hunt validation)
- **Minimum**: 1 GB RAM, 1 CPU core, 1 GB disk | **Host ports**: None required

## Installation & Quick Start

```sh
cd SOC-Labs/sigma-yara-hunting-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

## Configuration

- `docker-compose.yml` — lab services on an isolated `internal: true` network; host ports bound to `127.0.0.1` only.
- `config/`, `scripts/`, `templates/` (where present) — detection rules, proxy configs, and helpers.
- `.env.example` — copy to `.env` before `up.sh`.

## Exercises & Expected Results

1. **Sigma Telemetry Hunt (runs offline or in container)**:

   ```sh
   python3 scripts/run-hunt.py
   ```

   Expected result: 5 high/critical/medium hits across Execution, Defense Evasion, Lateral Movement, and Exfiltration, and 0 hits on benign `ls -la /tmp`.
2. **YARA Artifact Scan (inside hardened container)**:

   ```sh
   docker exec sigma-yara-hunter yara -r /lab/rules/yara/lab_threats.yar /lab/samples/generated
   ```

   Expected result: `Lab_Suspicious_Webshell_Marker` matches `benign_webshell_fixture.txt` and `Lab_Suspicious_Credential_Harvester_Strings` matches `benign_cred_fixture.txt`.
3. **Detection Porting**: Translate the Sigma rules into KQL queries for [elastic-security-lab](../elastic-security-lab/README.md) or XML rules for [Wazuh-labs](../Wazuh-labs/README.md), and run `lab_threats.yar` inside [velociraptor-lab](../velociraptor-lab/README.md) (`Generic.Detection.Yara.Glob`).

## Security Considerations

- No live malware is stored or downloaded; `setup.sh` generates plain-text synthetic marker files only.
- `sigma-yara-hunter` runs non-root (`10001:10001`), `read_only: true`, `cap_drop: ALL`, `no-new-privileges:true`, on `hunting-net` (`internal: true`).

## Troubleshooting

- **`run-hunt.py` reports missing samples**: the fixture files are generated, not committed. Run `bash scripts/setup.sh` first, then re-run the hunt.
- **`docker exec sigma-yara-hunter` fails with `No such container`**: the hunter is started by `bash scripts/up.sh` after the image build. Check `docker compose ps` and the build output; the container idles on `sleep infinity` so it stays available for scans.
- **YARA finds nothing in `/lab/samples/generated`**: confirm the fixtures exist (`ls samples/generated`) and that you kept the `-r` recursive flag, since matches live in individual `.txt` files, not the directory itself.
- **Scans fail writing results**: `output/` is the only writable path in the container (`read_only: true`). Point `-o` at `/lab/output` or drop the flag and read matches from stdout.
- **No Docker available**: the Sigma hunt is pure Python and still works offline via `python3 scripts/run-hunt.py`; only the YARA container scan requires Docker.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop container
bash scripts/down.sh --clean  # Stop container and remove generated fixtures/outputs
```

## References & Further Learning

- [SigmaHQ Rules](https://github.com/SigmaHQ/sigma)
- [pySigma](https://github.com/SigmaHQ/pySigma)
- [YARA Documentation](https://yara.readthedocs.io/)
- [MITRE ATT&CK](https://attack.mitre.org/)
