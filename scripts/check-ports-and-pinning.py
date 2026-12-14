#!/usr/bin/env python3
"""Enforce supply-chain image pinning (no :latest) and loopback port uniqueness."""
from __future__ import annotations

import collections
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Intentionally shared ports between full-stack vs standalone or mutually exclusive Wazuh stacks.
ALLOWED_SHARED_PORTS = {
    ("19000", "tcp"): {
        "SOC-Labs/soc-stack-lab/thehive/docker-compose.yml",
        "SOC-Labs/thehive-cortex-lab/docker-compose.yml",
    },
}


def check_no_latest() -> list[str]:
    errors: list[str] = []
    for pat in ("*docker-compose*.yml", "compose*.yml", "Dockerfile"):
        for path in sorted(ROOT.rglob(pat)):
            if any(part in path.parts for part in ("vendor", ".venv", ".git")):
                continue
            for lineno, line in enumerate(path.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
                stripped = line.strip()
                if stripped.startswith("#"):
                    continue
                if re.search(r'(?:^image:\s*|^FROM\s+)\S+:latest(?:\s|$)', stripped):
                    errors.append(f"{path.relative_to(ROOT)}:{lineno}: unpinned :latest tag ({stripped})")
    return errors


def check_port_collisions() -> list[str]:
    port_owners: dict[tuple[str, str], set[str]] = collections.defaultdict(set)
    port_re = re.compile(r'127\.0\.0\.1:(?:\$\{[A-Za-z0-9_]+:-(\d+)\}|(\d+)):\d+(?:/(tcp|udp))?')

    for pat in ("*docker-compose*.yml", "compose*.yml"):
        for cf in sorted(ROOT.rglob(pat)):
            if any(part in cf.parts for part in ("vendor", ".venv", ".git")):
                continue
            rel = str(cf.relative_to(ROOT))
            txt = cf.read_text(encoding="utf-8", errors="ignore")
            for m in port_re.finditer(txt):
                host_port = m.group(1) or m.group(2)
                proto = m.group(3) or "tcp"
                port_owners[(host_port, proto)].add(rel)

    errors: list[str] = []
    for key, owners in sorted(port_owners.items()):
        if len(owners) <= 1:
            continue
        if ALLOWED_SHARED_PORTS.get(key) == owners:
            continue
        port, proto = key
        errors.append(f"Port collision on 127.0.0.1:{port}/{proto}: {', '.join(sorted(owners))}")
    return errors


def main() -> int:
    pin_errors = check_no_latest()
    port_errors = check_port_collisions()

    if pin_errors:
        print("FAIL image pinning checks:", file=sys.stderr)
        for e in pin_errors:
            print(f"  - {e}", file=sys.stderr)
    else:
        print("PASS zero :latest image tags across all Dockerfiles and Compose files")

    if port_errors:
        print("FAIL loopback port collision checks:", file=sys.stderr)
        for e in port_errors:
            print(f"  - {e}", file=sys.stderr)
    else:
        print("PASS zero unintended loopback port collisions across all 28 labs")

    return 1 if (pin_errors or port_errors) else 0


if __name__ == "__main__":
    raise SystemExit(main())
