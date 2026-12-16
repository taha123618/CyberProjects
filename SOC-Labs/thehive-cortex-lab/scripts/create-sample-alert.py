#!/usr/bin/env python3
"""Create a sample incident alert & observables in TheHive 5 via REST API."""
import json
import os
import sys
import time
import urllib.error
import urllib.request


def main() -> int:
    api_key = os.environ.get("THEHIVE_API_KEY", "").strip()
    port = os.environ.get("THEHIVE_PORT", "19000").strip()
    if not api_key:
        print("Set THEHIVE_API_KEY in .env (from TheHive analyst user profile) before running.", file=sys.stderr)
        return 1

    payload = {
        "type": "soc-lab-exercise",
        "source": "thehive-cortex-lab",
        "sourceRef": f"lab-alert-{int(time.time())}",
        "title": "Suspicious Outbound C2 Connection & Malicious Hash Drop",
        "description": "Simulated Level 12 SOC alert for case triage and Cortex observable analysis.",
        "severity": 3,
        "tlp": 2,
        "pap": 2,
        "tags": ["SOC-Lab", "T1071", "T1204"],
        "observables": [
            {"dataType": "ip", "data": "198.51.100.42", "tlp": 2, "ioc": True, "message": "RFC 5737 simulated C2 IP"},
            {"dataType": "domain", "data": "c2-lab.example.invalid", "tlp": 2, "ioc": True, "message": "Simulated C2 domain"},
            {"dataType": "hash", "data": "275a021bbfb6489e54d471899f7db9d1663fc695ec2fe2a2c4538aabf651fd0f", "tlp": 2, "ioc": True, "message": "EICAR SHA-256 test hash"},
        ],
    }

    req = urllib.request.Request(
        f"http://127.0.0.1:{port}/api/v1/alert",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Authorization": f"Bearer {api_key}", "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            body = json.loads(resp.read().decode("utf-8"))
            print(f"Created TheHive alert id={body.get('_id')} title={body.get('title')}")
            return 0
    except urllib.error.HTTPError as exc:
        print(f"TheHive API error HTTP {exc.code}: {exc.read().decode(errors='ignore')}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
