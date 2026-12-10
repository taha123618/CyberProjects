# Sigma & YARA Detection Engineering & Threat Hunting Lab

A lightweight, containerized **Detection Engineering & Threat Hunting** lab under `SOC-Labs/sigma-yara-hunting-lab/` using **Sigma** (vendor-agnostic SIEM detection rules) and **YARA** (artifact & malware-pattern scanning) against safe synthetic fixtures.

## Objectives & Use Cases

- Author portable Sigma YAML rules (`rules/sigma/`) mapped to MITRE ATT&CK (`T1059.001`, `T1059.004`) and test them against ECS/Sysmon JSON telemetry (`scripts/run-hunt.py`).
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

## Exercises & Expected Results

1. **Sigma Telemetry Hunt (runs offline or in container)**:
   ```sh
   python3 scripts/run-hunt.py
   ```
   Expected result: 2 high/critical hits (`Lab Suspicious Encoded PowerShell Command` and `Lab Linux Reverse Shell via Bash or Python`) and 0 hits on benign `ls -la /tmp`.
2. **YARA Artifact Scan (inside hardened container)**:
   ```sh
   docker exec sigma-yara-hunter yara -r /lab/rules/yara/lab_threats.yar /lab/samples/generated
   ```
   Expected result: `Lab_Suspicious_Webshell_Marker` matches `benign_webshell_fixture.txt` and `Lab_Suspicious_Credential_Harvester_Strings` matches `benign_cred_fixture.txt`.
3. **Detection Porting**: Translate the Sigma rules into KQL queries for [elastic-security-lab](../elastic-security-lab/README.md) or XML rules for [Wazuh-labs](../Wazuh-labs/README.md), and run `lab_threats.yar` inside [velociraptor-lab](../velociraptor-lab/README.md) (`Generic.Detection.Yara.Glob`).

## Security Considerations

- No live malware is stored or downloaded; `setup.sh` generates plain-text synthetic marker files only.
- `sigma-yara-hunter` runs non-root (`10001:10001`), `read_only: true`, `cap_drop: ALL`, `no-new-privileges:true`, on `hunting-net` (`internal: true`).

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop container
bash scripts/down.sh --clean  # Stop container and remove generated fixtures/outputs
```
