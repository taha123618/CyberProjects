# Velociraptor Endpoint Visibility & DFIR Lab

A standalone **Velociraptor (`0.77.3`)** Digital Forensics and Incident Response (DFIR) lab under `SOC-Labs/velociraptor-lab/` with custom VQL hunting artifacts and an isolated Linux target container.

## Objectives & Use Cases

- Deploy Velociraptor Server (`127.0.0.1:18889`) on an isolated internal Docker network (`dfir-net`, `internal: true`).
- Author and run custom Velociraptor Query Language (VQL) artifacts ([Custom.Linux.Detection.CronAndTmpHunt.yaml](artifacts/Custom.Linux.Detection.CronAndTmpHunt.yaml)) alongside built-in collectors (`Linux.Sys.Pslist`, `Linux.Sys.Crontab`, `Linux.Network.NetstatEnriched`).
- Practice live endpoint triage, hash collection, and forensic timeline export.

## Architecture

```mermaid
flowchart LR
  A["Analyst Browser<br/>(https://127.0.0.1:18889)"] --> S["velo-lab-server<br/>(Velociraptor 0.77.3)"]
  S <-->|"mTLS Client Comms (8000)"| E["velo-lab-endpoint<br/>(Ubuntu 22.04 Target)"]
  V["artifacts/*.yaml<br/>(Custom VQL Hunts)"] --> S
```

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2, `openssl`
- **Minimum**: 2 GB RAM, 2 CPU cores, 5 GB disk
- Free loopback ports: `127.0.0.1:18889` (GUI), `127.0.0.1:18000` (Frontend)

## Installation & Quick Start

```sh
cd SOC-Labs/velociraptor-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

1. Open `https://127.0.0.1:18889` (`admin` / `VELOCIRAPTOR_PASSWORD` from `.env`).
2. Enroll a client (either copy the Linux binary + `client.config.yaml` generated in `./etc/` into `velo-lab-endpoint`, or enroll an isolated lab VM).
3. Import [artifacts/Custom.Linux.Detection.CronAndTmpHunt.yaml](artifacts/Custom.Linux.Detection.CronAndTmpHunt.yaml) under **View Artifacts -> Add an artifact**.

## Exercises & Expected Results

1. Plant benign forensic markers inside `velo-lab-endpoint`:
   ```sh
   VELO_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-artifacts.sh --yes
   ```
2. Run a Hunt for `Custom.Linux.Detection.CronAndTmpHunt` and built-in `Linux.Sys.Crontab`.
3. Expected results: `/etc/cron.d/velo_lab_test` appears in `CronEntries` and `/var/tmp/lab-forensics/staged_payload.txt` with its SHA-256 hash appears in `LabForensicsDrops`.
4. **Ecosystem Integration**: Attach collected CSV/JSON forensic bundles to cases in [thehive-cortex-lab](../thehive-cortex-lab/README.md) or run YARA rules from [sigma-yara-hunting-lab](../sigma-yara-hunting-lab/README.md) via `Generic.Detection.Yara.Glob`.

## Security Considerations

- Never distribute `server.config.yaml` to endpoints — share only `client.config.yaml`.
- All host ports bind strictly to `127.0.0.1`, `.env` is mode `600`, and `dfir-net` is `internal: true`.

## Cleanup & Reset

```sh
bash scripts/down.sh          # Stop containers, keep datastore
bash scripts/down.sh --clean  # Stop containers and wipe etc/ and datastore/
```
