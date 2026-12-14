#!/usr/bin/env python3
"""Zero-VM Active Directory BloodHound-style ACL, Kerberos, and delegation posture analyzer."""
from __future__ import annotations

import collections
import json
import pathlib
import sys


def find_shortest_path(acls: list[dict], start: str, goal: str) -> list[str] | None:
    graph: dict[str, list[tuple[str, str]]] = collections.defaultdict(list)
    for edge in acls:
        graph[edge["principal"]].append((edge["target"], edge["right"]))

    queue: collections.deque[tuple[str, list[str]]] = collections.deque([(start, [start])])
    visited = {start}
    while queue:
        node, path = queue.popleft()
        if node == goal:
            return path
        for nxt, right in graph.get(node, []):
            if nxt not in visited:
                visited.add(nxt)
                queue.append((nxt, path + [f"--({right})-->", nxt]))
    return None


def audit_ad_snapshot(data: dict) -> list[dict[str, str]]:
    findings: list[dict[str, str]] = []

    for u in data.get("users", []):
        if not u.get("enabled", True):
            continue
        name = u["samAccountName"]
        if u.get("dont_req_preauth"):
            findings.append({
                "severity": "HIGH",
                "object": name,
                "issue": "AS-REP Roastable account (DONT_REQ_PREAUTH enabled)",
                "remediation": "Re-enable Kerberos pre-authentication on the account and rotate its password.",
            })
        if u.get("spns") and not u.get("gmsa", False):
            enctypes = u.get("supported_enctypes", [])
            sev = "HIGH" if "RC4_HMAC" in enctypes else "MEDIUM"
            findings.append({
                "severity": sev,
                "object": name,
                "issue": f"Kerberoastable user SPN ({', '.join(u['spns'])}) with {', '.join(enctypes) or 'default'} encryption",
                "remediation": "Migrate service account to a Group Managed Service Account (gMSA) and enforce AES256-only Kerberos.",
            })

    for c in data.get("computers", []):
        if c.get("unconstrained_delegation") and not c.get("is_dc", False):
            findings.append({
                "severity": "CRITICAL",
                "object": c["name"],
                "issue": "Non-DC computer configured with Unconstrained Kerberos Delegation",
                "remediation": "Disable Unconstrained Delegation; use Resource-Based Constrained Delegation (RBCD) or Constrained Delegation only where required.",
            })

    acls = data.get("acls", [])
    for u in data.get("users", []):
        if u.get("adminCount"):
            continue
        path = find_shortest_path(acls, u["samAccountName"], "Domain Admins")
        if path:
            findings.append({
                "severity": "CRITICAL",
                "object": u["samAccountName"],
                "issue": f"Privilege escalation ACL path to Domain Admins: {' '.join(path)}",
                "remediation": "Remove excessive GenericAll/WriteDacl rights on privileged groups and enforce Tier-0 administrative separation.",
            })

    return findings


def main() -> int:
    default_path = pathlib.Path(__file__).resolve().parent.parent / "samples" / "lab-ad-snapshot.json"
    src = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else default_path
    data = json.loads(src.read_text(encoding="utf-8"))
    findings = audit_ad_snapshot(data)
    print(f"Audited synthetic AD domain '{data.get('domain')}' -> {len(findings)} finding(s)")
    for f in findings:
        print(f"  [{f['severity']}] {f['object']}: {f['issue']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
