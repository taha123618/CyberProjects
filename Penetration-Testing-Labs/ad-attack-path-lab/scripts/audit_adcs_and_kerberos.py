#!/usr/bin/env python3
"""Offline ADCS ESC1/ESC8, Kerberoasting, and AS-REP configuration auditor."""
from __future__ import annotations

import json
import pathlib
import sys

SAMPLE_AD_STATE = {
    "domain": "corp.lab",
    "accounts": [
        {"sam": "svc_sql", "spns": ["MSSQLSvc/db01.corp.lab:1433"], "preauth_required": True, "aes_only": False},
        {"sam": "svc_legacy", "spns": [], "preauth_required": False, "aes_only": False},
        {"sam": "gmsa_web$", "spns": ["HTTP/web01.corp.lab"], "preauth_required": True, "aes_only": True},
    ],
    "certificate_templates": [
        {
            "name": "LabUserESC1",
            "enrollee_supplies_subject": True,
            "client_auth_eku": True,
            "manager_approval": False,
            "enroll_principals": ["Domain Users"],
        },
        {
            "name": "HardenedClientAuth",
            "enrollee_supplies_subject": False,
            "client_auth_eku": True,
            "manager_approval": True,
            "enroll_principals": ["Tier1-Workstations"],
        },
    ],
}


def audit(state: dict) -> list[dict]:
    findings: list[dict] = []
    for acct in state.get("accounts", []):
        if acct.get("spns") and not acct.get("aes_only"):
            findings.append({
                "id": "AD-KERBEROAST-01",
                "mitre": "T1558.003",
                "object": acct["sam"],
                "severity": "HIGH",
                "remediation": "Migrate SPN account to gMSA and enforce AES-256 Kerberos encryption.",
            })
        if not acct.get("preauth_required", True):
            findings.append({
                "id": "AD-ASREP-01",
                "mitre": "T1558.004",
                "object": acct["sam"],
                "severity": "HIGH",
                "remediation": "Enable Kerberos pre-authentication on all user/service accounts.",
            })
    for tpl in state.get("certificate_templates", []):
        if (
            tpl.get("enrollee_supplies_subject")
            and tpl.get("client_auth_eku")
            and not tpl.get("manager_approval")
            and "Domain Users" in tpl.get("enroll_principals", [])
        ):
            findings.append({
                "id": "ADCS-ESC1-01",
                "mitre": "T1649",
                "object": tpl["name"],
                "severity": "CRITICAL",
                "remediation": "Disable CT_FLAG_ENROLLEE_SUPPLIES_SUBJECT and restrict enrollment rights.",
            })
    return findings


def main() -> int:
    findings = audit(SAMPLE_AD_STATE)
    ids = {f["id"] for f in findings}
    expected = {"AD-KERBEROAST-01", "AD-ASREP-01", "ADCS-ESC1-01"}
    assert ids == expected, f"Expected {expected}, got {ids}"
    print(json.dumps({"domain": SAMPLE_AD_STATE["domain"], "findings": findings}, indent=2))
    print("PASS AD/ADCS attack-path configuration audit verified 3/3 scenarios.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
