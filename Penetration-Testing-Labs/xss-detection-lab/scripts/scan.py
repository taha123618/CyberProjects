#!/usr/bin/env python3
"""Offline XSS payload detector.

Usage:
    python3 scripts/scan.py --log samples/xss.log
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

PATTERNS = [
    (re.compile(r"<script[^>]*>", re.IGNORECASE), "script tag"),
    (re.compile(r"onerror\s*=", re.IGNORECASE), "onerror handler"),
    (re.compile(r"onload\s*=", re.IGNORECASE), "onload handler"),
    (re.compile(r"javascript:", re.IGNORECASE), "javascript: URI"),
    (re.compile(r"<img[^>]*>", re.IGNORECASE), "img tag"),
    (re.compile(r"alert\s*\(", re.IGNORECASE), "alert call"),
]


def scan(text: str) -> list[tuple[str, int, str]]:
    hits: list[tuple[str, int, str]] = []
    for lineno, line in enumerate(text.splitlines(), 1):
        for pat, label in PATTERNS:
            if pat.search(line):
                hits.append((label, lineno, line.strip()))
                break
    return hits


def main() -> int:
    parser = argparse.ArgumentParser(description="Detect XSS payloads in an HTTP log.")
    parser.add_argument("--log", required=True, help="Path to log file")
    args = parser.parse_args()

    log_path = Path(args.log)
    if not log_path.is_file():
        print(f"ERROR: log file not found: {log_path}", file=sys.stderr)
        return 2

    hits = scan(log_path.read_text(encoding="utf-8", errors="ignore"))
    print(f"Scanned {log_path} -> {len(hits)} suspicious request(s)")
    for label, lineno, line in hits:
        print(f"  [XSS] {label} :: line {lineno}: {line}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
