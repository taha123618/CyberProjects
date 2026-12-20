# Memory Forensics (Volatility 3) Lab

A standalone **Volatility 3 (`2.28.0`)** memory-forensics workstation under `SOC-Labs/memory-forensics-lab/`. Complements the endpoint-focused [velociraptor-lab](../velociraptor-lab/README.md) and the case-management [thehive-cortex-lab](../thehive-cortex-lab/README.md) with RAM-image triage: process enumeration, network artifacts, command-line recovery, code-injection detection, and IOC hunting.

## Objectives & Use Cases

- Run Volatility 3 against a memory dump entirely inside an isolated container (no host Python dependency).
- Enumerate processes, process trees, network connections, and command lines from a RAM image.
- Detect injected code / hollowed processes with `windows.malfind`.
- Hunt for malware indicators and export suspicious binaries from memory.
- Practice safe handling of malware-infected memory images.

## Architecture

```mermaid
flowchart LR
  D["Memory dump<br/>(samples/, read-only mount)"] --> V["volatility container<br/>(Volatility 3.28.0)"]
  V --> O["output/<br/>(plugin text artifacts)"]
  V --- N["memory-forensics-net<br/>(internal: true, no egress)"]
```

Network planes: `memory-forensics-net` is `internal: true` with no published ports. This lab is a CLI/analysis tool, not a service, so there is no host-facing hop. Memory dumps and extracted artifacts stay inside the container's mounted volumes and are never committed (see `.gitignore`).

**Safety note:** sample memory dumps are taken from malware-infected hosts. Never execute extracted binaries, never mount the samples directory into a host shell, and never reconnect them to a production network. Analyze only inside this isolated lab.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2
- **Minimum**: 2 GB RAM, 2 CPU cores, 5 GB disk (plus the size of any memory dump)
- Network access only if you choose to fetch the optional public sample dump

## Installation & Quick Start

```sh
cd SOC-Labs/memory-forensics-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

Optional: fetch a public training dump (Cridex, ~512 MB, Volatility Foundation reference sample):

```sh
bash scripts/fetch-sample.sh
```

## Configuration

- `docker-compose.yml` — lab services on an isolated `internal: true` network; host ports bound to `127.0.0.1` only.
- `config/`, `scripts/`, `templates/` (where present) — detection rules, proxy configs, and helpers.
- `.env.example` — copy to `.env` before `up.sh`.

## Exercises & Expected Results

1. Verify the Volatility build inside the container:

   ```sh
   docker compose exec volatility vol --version
   ```

   Expected: `Volatility 3 Framework 2.28.0` (or the pinned version).

2. List available plugins:

   ```sh
   docker compose exec volatility vol --help | head -40
   ```

   Expected: plugin families `windows.*`, `linux.*`, `mac.*`.

3. Run the full triage against a dump:

   ```sh
   bash scripts/analyze.sh cridex.vmem
   ls output/
   ```

   Expected files: `info.txt`, `pslist.txt`, `pstree.txt`, `netscan.txt`, `cmdline.txt`, `malfind.txt`.

   Note: the Cridex sample is a legacy Windows XP SP2 x86 image. Volatility 3 resolves OS symbols (PDB/ISF) on first use; the first run of `windows.pslist` etc. triggers a symbol lookup that needs network egress. Because this lab runs on an isolated (`internal: true`) network, pre-warm the symbol cache once by running the container with network access (e.g. temporarily attach it to a non-internal network) or mount a pre-populated symbols volume. Modern Windows 10/11 dumps use ISF tables that Volatility 3 can resolve offline once cached.

4. Inspect suspicious processes (after symbols are cached):

   ```sh
   docker compose exec volatility vol -f /forensics/samples/cridex.vmem windows.pslist
   docker compose exec volatility vol -f /forensics/samples/cridex.vmem windows.malfind
   ```

   Expected: process list including `reader_sl.exe` and malfind hits pointing at injected code regions.

## Troubleshooting

- **`vol: command not found`**: the image did not build. Re-run `bash scripts/up.sh` (which uses `--build`) and check `docker compose logs`.
- **Plugin errors / missing symbols**: Volatility 3 downloads symbol tables on first use; ensure the container has network egress at build time (the compose network is internal, but the *build* stage uses the default bridge). Re-run with `docker compose build --no-cache`.
- **Out of memory / OOM kill**: large dumps need RAM. Raise the container memory limit or use a smaller dump.
- **`fetch-sample.sh` checksum mismatch**: re-download; do not bypass the SHA-256 check.
- **No sample dump present**: `analyze.sh` will fail fast; fetch one first or place your own dump in `samples/`.

## Security Considerations

- Memory dumps and extracted artifacts are potentially malware. They are gitignored and stay in `samples/` / `output/`.
- Never execute extracted binaries on the host. Analyze only inside the container.
- The container has no published ports and runs on an internal network.

## Resource Requirements

- **Minimum**: 2 GB RAM, 2 CPU, 5 GB disk
- **Recommended**: 4 GB RAM, 4 CPU, 10+ GB disk (for 512 MB–1 GB dumps)

## Cleanup

```sh
bash scripts/down.sh          # stop container
bash scripts/down.sh --clean  # also clear output/
```

To remove the image and volumes:

```sh
docker rmi memory-forensics-lab:vol3
```

## References & Further Learning

- [Volatility 3](https://github.com/volatilityfoundation/volatility3)
- [Volatility Foundation Wiki](https://github.com/volatilityfoundation/volatility/wiki)
- [NIST CFReDS Reference Images](https://cfreds.nist.gov/)
