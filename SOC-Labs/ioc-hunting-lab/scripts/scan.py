#!/usr/bin/env python3
"""Offline IOC hunter.

Usage:
    python3 scripts/scan.py --log samples/malicious.log --iocs config/iocs.txt
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path


def load_iocs(path: Path) -> list[str]:
    iocs: list[str] = []
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        iocs.append(line)
    return iocs


def scan(log_text: str, iocs: list[str]) -> list[tuple[str, str]]:
    hits: list[tuple[str, str]] = []
    for ioc in iocs:
        # Word-ish match to reduce false positives; case-insensitive for domains/ua
        pattern = re.compile(re.escape(ioc), re.IGNORECASE)
        for lineno, line in enumerate(log_text.splitlines(), 1):
            if pattern.search(line):
                hits.append((ioc, f"line {lineno}: {line.strip()}"))
    return hits


def main() -> int:
    parser = argparse.ArgumentParser(description="Hunt IOCs in a log file.")
    parser.add_argument("--log", required=True, help="Path to log file")
    parser.add_argument("--iocs", default="config/iocs.txt", help="Path to IOC feed")
    args = parser.parse_args()

    log_path = Path(args.log)
    ioc_path = Path(args.iocs)
    if not log_path.is_file():
        print(f"ERROR: log file not found: {log_path}", file=sys.stderr)
        return 2
    if not ioc_path.is_file():
        print(f"ERROR: IOC feed not found: {ioc_path}", file=sys.stderr)
        return 2

    iocs = load_iocs(ioc_path)
    hits = scan(log_path.read_text(encoding="utf-8", errors="ignore"), iocs)

    print(f"Scanned {log_path} against {len(iocs)} IOCs -> {len(hits)} hit(s)")
    for ioc, detail in hits:
        print(f"  [MATCH] {ioc} :: {detail}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
