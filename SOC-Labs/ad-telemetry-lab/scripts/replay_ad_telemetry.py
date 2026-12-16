#!/usr/bin/env python3
"""Synthetic Active Directory + Sysmon telemetry generator and offline/online detector."""
from __future__ import annotations

import argparse
import json
import sys
import urllib.request
from datetime import datetime, timezone

SAMPLE_EVENTS = [
    {
        "channel": "Security",
        "event_id": 4769,
        "host": "dc01.corp.lab",
        "service_name": "MSSQLSvc/db01.corp.lab:1433",
        "ticket_encryption_type": "0x17",
        "source_ip": "192.168.57.20",
        "account": "jdoe",
        "mitre_expected": "T1558.003",
        "scenario": "Kerberoasting RC4 TGS Request",
    },
    {
        "channel": "Security",
        "event_id": 4768,
        "host": "dc01.corp.lab",
        "pre_auth_type": "0",
        "ticket_encryption_type": "0x17",
        "source_ip": "192.168.57.20",
        "account": "svc_legacy_asrep",
        "mitre_expected": "T1558.004",
        "scenario": "AS-REP Roasting (Pre-Auth Disabled)",
    },
    {
        "channel": "Security",
        "event_id": 4886,
        "host": "ca01.corp.lab",
        "certificate_template": "LabUserESC1",
        "subject_alt_name": "upn=administrator@corp.lab",
        "requester": "CORP\\jdoe",
        "mitre_expected": "T1649",
        "scenario": "ADCS ESC1 Subject Alternative Name Request",
    },
    {
        "channel": "Microsoft-Windows-Sysmon/Operational",
        "event_id": 10,
        "host": "ws01.corp.lab",
        "source_image": "C:\\Users\\Public\\procdump64.exe",
        "target_image": "C:\\Windows\\System32\\lsass.exe",
        "granted_access": "0x1010",
        "mitre_expected": "T1003.001",
        "scenario": "LSASS Credential Memory Access",
    },
    {
        "channel": "Microsoft-Windows-Sysmon/Operational",
        "event_id": 3,
        "host": "ws01.corp.lab",
        "image": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
        "destination_ip": "192.168.57.10",
        "destination_port": 5985,
        "mitre_expected": "T1021.006",
        "scenario": "WinRM Lateral Movement Connection",
    },
]


def detect(event: dict) -> list[str]:
    alerts: list[str] = []
    eid = event.get("event_id")
    if eid == 4769 and event.get("ticket_encryption_type") == "0x17" and "/" in str(event.get("service_name", "")):
        alerts.append("T1558.003:Kerberoasting_RC4_TGS")
    if eid == 4768 and str(event.get("pre_auth_type")) == "0":
        alerts.append("T1558.004:ASREP_Roasting_NoPreAuth")
    if eid == 4886 and "administrator" in str(event.get("subject_alt_name", "")).lower():
        alerts.append("T1649:ADCS_ESC1_SAN_Impersonation")
    if eid == 10 and str(event.get("target_image", "")).lower().endswith("lsass.exe"):
        alerts.append("T1003.001:Sysmon_LSASS_Access")
    if eid == 3 and event.get("destination_port") in (445, 5985) and "powershell" in str(event.get("image", "")).lower():
        alerts.append("T1021.006:Sysmon_WinRM_Lateral_Movement")
    return alerts


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--endpoint", default="", help="Optional Fluent Bit HTTP endpoint, e.g. http://127.0.0.1:15985")
    args = parser.parse_args()

    now = datetime.now(timezone.utc).isoformat()
    fired = 0
    for ev in SAMPLE_EVENTS:
        record = dict(ev, timestamp=now)
        hits = detect(record)
        assert hits, f"Expected detection for scenario: {ev['scenario']}"
        fired += len(hits)
        record["detections"] = hits
        if args.endpoint:
            req = urllib.request.Request(
                args.endpoint,
                data=json.dumps(record).encode("utf-8"),
                headers={"Content-Type": "application/json"},
            )
            with urllib.request.urlopen(req, timeout=5) as resp:
                assert 200 <= resp.status < 300, f"Collector returned {resp.status}"
        print(f"DETECTED {hits[0]} <- {ev['scenario']}")

    print(f"PASS verified {fired}/{len(SAMPLE_EVENTS)} AD & Sysmon detection scenarios.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
