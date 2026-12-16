#!/usr/bin/env python3
"""Purple-Team Bridge: convert Cowrie JSON logs into MISP IOC bundle, Wazuh CDB, and Suricata rules."""
from __future__ import annotations

import argparse
import ipaddress
import json
import pathlib
import sys

SYNTHETIC_SAMPLE = [
    {"eventid": "cowrie.login.failed", "src_ip": "198.51.100.88", "username": "admin"},
    {"eventid": "cowrie.session.file_download", "src_ip": "198.51.100.88", "shasum": "275a021bbfb6489e54d471899f7db9d1663fc695ec2fe2a2c4538aabf651fd0f"},
    {"eventid": "cowrie.login.failed", "src_ip": "127.0.0.1", "username": "ignored-loopback"},
]


def is_exportable_ip(raw: str) -> bool:
    try:
        ip = ipaddress.ip_address(raw)
    except ValueError:
        return False
    if ip.is_loopback or ip.is_unspecified or ip.is_multicast:
        return False
    # Allow RFC 5737 documentation ranges for lab exercises; skip RFC 1918 private IPs.
    doc_nets = (
        ipaddress.ip_network("192.0.2.0/24"),
        ipaddress.ip_network("198.51.100.0/24"),
        ipaddress.ip_network("203.0.113.0/24"),
    )
    if any(ip in net for net in doc_nets):
        return True
    return not ip.is_private


def convert_events(events: list[dict]) -> tuple[dict, list[str], list[str]]:
    ips: set[str] = set()
    hashes: set[str] = set()
    for ev in events:
        src = str(ev.get("src_ip", "")).strip()
        if src and is_exportable_ip(src):
            ips.add(src)
        sha = str(ev.get("shasum", "")).strip().lower()
        if len(sha) == 64 and all(c in "0123456789abcdef" for c in sha):
            hashes.add(sha)

    attributes = []
    cdb_lines = []
    suricata_lines = []
    sid = 2000901

    for ip in sorted(ips):
        attributes.append({
            "category": "Network activity",
            "type": "ip-src",
            "value": ip,
            "to_ids": True,
            "comment": "Observed in Cowrie honeypot lab",
        })
        cdb_lines.append(f"{ip}:cowrie_honeypot_src")
        suricata_lines.append(
            f'alert ip {ip} any -> $HOME_NET any (msg:"PURPLE-TEAM Cowrie Honeypot Source IP {ip}"; sid:{sid}; rev:1;)'
        )
        sid += 1

    for sha in sorted(hashes):
        attributes.append({
            "category": "Payload delivery",
            "type": "sha256",
            "value": sha,
            "to_ids": True,
            "comment": "Download hash observed in Cowrie honeypot lab",
        })
        cdb_lines.append(f"{sha}:cowrie_honeypot_sha256")

    misp_bundle = {
        "Event": {
            "info": "Purple-Team Export: Cowrie Honeypot Indicators",
            "threat_level_id": "2",
            "analysis": "2",
            "distribution": "0",
            "published": True,
            "Tag": [{"name": "tlp:amber"}, {"name": "source:cowrie-honeypot-lab"}],
            "Attribute": attributes,
        }
    }
    return misp_bundle, cdb_lines, suricata_lines


def main() -> int:
    parser = argparse.ArgumentParser(description="Convert Cowrie JSON logs to MISP/Wazuh/Suricata artifacts.")
    parser.add_argument("--input", type=pathlib.Path, help="Path to cowrie.json NDJSON log")
    parser.add_argument("--sample", action="store_true", help="Use built-in synthetic RFC 5737 sample events")
    parser.add_argument("--out-dir", type=pathlib.Path, required=True, help="Output directory")
    args = parser.parse_args()

    if args.sample:
        events = SYNTHETIC_SAMPLE
    elif args.input:
        events = [
            json.loads(line)
            for line in args.input.read_text(encoding="utf-8", errors="ignore").splitlines()
            if line.strip()
        ]
    else:
        print("Provide either --input <cowrie.json> or --sample", file=sys.stderr)
        return 2

    bundle, cdb, suri = convert_events(events)
    args.out_dir.mkdir(parents=True, exist_ok=True)
    (args.out_dir / "cowrie-misp-bundle.json").write_text(json.dumps(bundle, indent=2) + "\n", encoding="utf-8")
    (args.out_dir / "cowrie-wazuh.cdb").write_text("\n".join(cdb) + ("\n" if cdb else ""), encoding="utf-8")
    (args.out_dir / "cowrie-suricata.rules").write_text("\n".join(suri) + ("\n" if suri else ""), encoding="utf-8")
    print(f"Exported {len(bundle['Event']['Attribute'])} IOC(s) to {args.out_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
