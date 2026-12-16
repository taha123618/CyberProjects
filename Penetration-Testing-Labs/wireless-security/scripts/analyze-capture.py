#!/usr/bin/env python3
"""Offline 802.11 wireless posture auditor for synthetic lab capture telemetry."""
from __future__ import annotations

import json
import pathlib
import sys


def audit_telemetry(data: dict) -> list[dict[str, str]]:
    authorized_ssids = set(data.get("authorized_ssids", []))
    authorized_bssids = {b.lower() for b in data.get("authorized_bssids", [])}
    findings: list[dict[str, str]] = []

    for ap in data.get("access_points", []):
        ssid = str(ap.get("ssid", "<hidden>"))
        bssid = str(ap.get("bssid", "")).lower()
        sec = str(ap.get("security", "")).upper()
        cipher = str(ap.get("cipher", "")).upper()
        pmf = str(ap.get("pmf", "")).lower()
        wps = bool(ap.get("wps_enabled", False))

        if ssid in authorized_ssids and bssid not in authorized_bssids:
            findings.append({
                "severity": "HIGH",
                "ssid": ssid,
                "bssid": bssid,
                "issue": "Possible Rogue AP / Evil Twin (unauthorized BSSID advertising corporate SSID)",
                "remediation": "Enable WIDS/WIPS containment, enforce 802.1X server certificate validation, and alert on unknown BSSIDs.",
            })
        if sec in {"OPEN", "WEP"}:
            findings.append({
                "severity": "HIGH",
                "ssid": ssid,
                "bssid": bssid,
                "issue": f"Unencrypted or broken authentication ({sec})",
                "remediation": "Decommission OPEN/WEP SSIDs; migrate to WPA3-SAE or WPA3-Enterprise (802.1X).",
            })
        if "TKIP" in cipher:
            findings.append({
                "severity": "MEDIUM",
                "ssid": ssid,
                "bssid": bssid,
                "issue": "Deprecated TKIP cipher enabled",
                "remediation": "Disable TKIP and require AES-CCMP or GCMP-256.",
            })
        if wps:
            findings.append({
                "severity": "MEDIUM",
                "ssid": ssid,
                "bssid": bssid,
                "issue": "WPS enabled (vulnerable to PIN brute-force / Pixie Dust)",
                "remediation": "Disable WPS on all access points.",
            })
        if sec.startswith("WPA2") and pmf != "required":
            findings.append({
                "severity": "LOW",
                "ssid": ssid,
                "bssid": bssid,
                "issue": "802.11w Protected Management Frames (PMF) not required",
                "remediation": "Enable PMF (802.11w) required/capable and plan migration to WPA3-SAE.",
            })
    return findings


def main() -> int:
    default_path = pathlib.Path(__file__).resolve().parent.parent / "samples" / "wifi-audit-telemetry.json"
    src = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else default_path
    data = json.loads(src.read_text(encoding="utf-8"))
    findings = audit_telemetry(data)

    print(f"Audited {len(data.get('access_points', []))} synthetic APs -> {len(findings)} finding(s)")
    for f in findings:
        print(f"  [{f['severity']}] {f['ssid']} ({f['bssid']}): {f['issue']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
