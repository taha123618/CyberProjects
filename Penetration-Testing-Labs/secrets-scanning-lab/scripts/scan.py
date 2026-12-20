#!/usr/bin/env python3
"""Offline secrets scanner for the secrets-scanning lab.

Scans a target directory for leaked credentials and tokens using a small set
of high-signal regular expressions. Writes a JSON report and prints a summary
line: ``FINDINGS: <n>``.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

PATTERNS: dict[str, re.Pattern[str]] = {
    "aws_access_key": re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    "github_token": re.compile(r"\bghp_[A-Za-z0-9]{36}\b"),
    "github_fine_grained": re.compile(r"\bgithub_pat_[A-Za-z0-9_]{82}\b"),
    "slack_token": re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{10,}\b"),
    "private_key_header": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----"),
    "jwt": re.compile(r"\beyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b"),
    "generic_password": re.compile(
        r'(?i)\b(?:password|passwd|pwd|secret)\s*[:=]\s*["\'][^"\']{6,}["\']'
    ),
    "generic_api_key": re.compile(
        r'(?i)\b(?:api[_-]?key|apikey|access[_-]?token)\s*[:=]\s*["\'][A-Za-z0-9_\-]{16,}["\']'
    ),
}

SKIP_EXTENSIONS = {".png", ".jpg", ".jpeg", ".gif", ".ico", ".bin", ".exe"}


def scan_file(path: Path) -> list[dict]:
    findings: list[dict] = []
    if path.suffix.lower() in SKIP_EXTENSIONS:
        return findings
    try:
        text = path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return findings
    for lineno, line in enumerate(text.splitlines(), start=1):
        for name, pattern in PATTERNS.items():
            for match in pattern.finditer(line):
                snippet = match.group(0)
                if len(snippet) > 60:
                    snippet = snippet[:27] + "..." + snippet[-27:]
                findings.append(
                    {
                        "file": str(path),
                        "line": lineno,
                        "pattern": name,
                        "match": snippet,
                    }
                )
    return findings


def scan_dir(target: Path) -> list[dict]:
    findings: list[dict] = []
    if target.is_file():
        return scan_file(target)
    for root, dirs, files in os.walk(target):
        # skip hidden VCS dirs
        dirs[:] = [d for d in dirs if d not in {".git", "__pycache__", "node_modules"}]
        for name in files:
            findings.extend(scan_file(Path(root) / name))
    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description="Offline secrets scanner")
    parser.add_argument("target", help="file or directory to scan")
    parser.add_argument("--out", default=None, help="write JSON report to this path")
    args = parser.parse_args()

    target = Path(args.target)
    if not target.exists():
        print(f"ERROR: target not found: {target}", file=sys.stderr)
        return 2

    findings = scan_dir(target)
    report = {"target": str(target), "count": len(findings), "findings": findings}

    if args.out:
        out_path = Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(json.dumps(report, indent=2), encoding="utf-8")

    print(f"FINDINGS: {len(findings)}")
    for f in findings:
        print(f"  {f['file']}:{f['line']} [{f['pattern']}] {f['match']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
