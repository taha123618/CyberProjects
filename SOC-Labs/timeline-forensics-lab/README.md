# Timeline Forensics (Plaso) Lab

A standalone **Plaso (`20261027`)** timeline-generation lab under `SOC-Labs/timeline-forensics-lab/`. Complements the memory-focused [memory-forensics-lab](../memory-forensics-lab/README.md) with disk-image / artifact timeline reconstruction (`log2timeline` + `psort`), producing super-timelines for DFIR investigation. Complements [velociraptor-lab](../velociraptor-lab/README.md) (live endpoint triage) with offline forensic analysis.

## Objectives & Use Cases

- Generate a Plaso storage file from a source image or directory.
- Sort and export the storage file to a CSV super-timeline (`psort`).
- Practice offline forensic analysis of disk artifacts (registry, event logs, prefetch, browser history) without booting the source.
- Correlate timeline events with memory-forensics findings from the memory-forensics lab.

## Architecture

```mermaid
flowchart LR
  S["Source image / directory<br/>(samples/, read-only)"] --> P["plaso container<br/>(log2timeline + psort)"]
  P --> O["output/<br/>(.plaso + .csv)"]
  P --- N["timeline-forensics-net<br/>(internal: true, no egress)"]
```

Network planes: `timeline-forensics-net` is `internal: true` with no published ports. This is a CLI analysis tool; there is no host-facing hop.

**Safety note:** forensic images may contain malware. Analyze only inside this isolated lab; never execute extracted binaries on the host.

## Prerequisites & Resources

- Docker Engine / Docker Desktop with Compose v2
- **Minimum**: 2 GB RAM, 2 CPU cores, 5 GB disk (plus source image size)
- Note: the Plaso image is amd64; on Apple Silicon it runs under emulation and timeline generation is slow.

## Installation & Quick Start

```sh
cd SOC-Labs/timeline-forensics-lab
bash scripts/validate.sh
bash scripts/setup.sh
bash scripts/up.sh
```

## Configuration

- `docker-compose.yml` — plaso service on an isolated internal network, samples/output volume mounts.
- `.env.example` — timezone.
- `scripts/analyze.sh` — runs `log2timeline` then `psort` against a sample.

## Exercises & Expected Results

1. Verify the Plaso build:

   ```sh
   docker compose exec plaso /usr/bin/log2timeline.py --version
   ```

   Expected: `plaso - log2timeline version 20261027` (or newer).

2. Generate a timeline from a small source directory:

   ```sh
   mkdir -p samples/demo && echo "hello" > samples/demo/note.txt
   bash scripts/analyze.sh demo
   ls output/
   ```

   Expected: `demo.plaso` and `demo.csv` (CSV may be empty for a trivial source; the storage file should be created).

3. Inspect the storage file:

   ```sh
   docker compose exec plaso /usr/bin/pinfo.py /data/output/demo.plaso
   ```

   Expected: storage file metadata and event count.

## Troubleshooting

- **`log2timeline` slow on Apple Silicon**: the image is amd64; run on a native x86 host or allow time.
- **No events in CSV**: trivial sources produce few/no events; use a real disk image for meaningful output.
- **Container exits**: ensure `entrypoint` override is in place (`tail -f /dev/null`); check `docker compose logs`.
- **Permission errors on output**: the container writes as root; output files are owned by root on the host.

## Security Considerations

- Forensic images and extracted artifacts are potentially malware. They are gitignored and stay in `samples/` / `output/`.
- Never execute extracted binaries on the host. Analyze only inside the container.
- The container has no published ports and runs on an internal network.

## Resource Requirements

- **Minimum**: 2 GB RAM, 2 CPU, 5 GB disk
- **Recommended**: 4 GB RAM, 4 CPU, 20+ GB disk (for real disk images)

## Cleanup

```sh
bash scripts/down.sh          # stop container
bash scripts/down.sh --clean  # also clear output/
```

## References & Further Learning

- [Plaso Documentation](https://plaso.readthedocs.io/)
- [Plaso Source Repository](https://github.com/log2timeline/plaso)
- [SANS SIFT Workstation](https://www.sans.org/tools/sift-workstation/)
