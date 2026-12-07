#!/var/ossec/framework/python/bin/python3
"""Forward high-severity Wazuh alerts to the local SOAR webhook receiver."""
import json
import sys

import requests


def _severity(level):
    if level >= 12:
        return "critical"
    if level >= 10:
        return "high"
    if level >= 7:
        return "medium"
    return "low"


def build_payload(alert):
    rule = alert.get("rule") or {}
    agent = alert.get("agent") or {}
    data = alert.get("data") or {}
    syscheck = alert.get("syscheck") or {}
    try:
        level = int(rule.get("level", 0) or 0)
    except (TypeError, ValueError):
        level = 0
    ips = sorted({
        ip.strip()
        for ip in (data.get("srcip"), data.get("src_ip"), data.get("dstip"), data.get("dest_ip"))
        if isinstance(ip, str) and ip.strip()
    })
    hashes = {
        k: syscheck.get(k).strip()
        for k in ("sha256_after", "sha1_after", "md5_after")
        if isinstance(syscheck.get(k), str) and syscheck.get(k).strip()
    }
    return {
        "alert_id": str(alert.get("id") or alert.get("timestamp") or "unknown"),
        "timestamp": alert.get("timestamp"),
        "severity": _severity(level),
        "rule": {
            "id": rule.get("id"),
            "level": level,
            "description": rule.get("description"),
            "mitre": rule.get("mitre"),
        },
        "agent": {
            "id": agent.get("id"),
            "name": agent.get("name"),
            "ip": agent.get("ip"),
        },
        "observables": {
            "ips": ips,
            "hashes": hashes,
            "path": syscheck.get("path"),
        },
    }


def main():
    if len(sys.argv) < 4:
        print("Usage: custom-webhook.py <alert_file> <api_key> <hook_url>", file=sys.stderr)
        sys.exit(1)
    alert_path, api_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    with open(alert_path, encoding="utf-8") as fh:
        alert = json.load(fh)
    try:
        resp = requests.post(
            hook_url,
            json=build_payload(alert),
            headers={"Authorization": f"Bearer {api_key}"},
            timeout=10,
        )
        resp.raise_for_status()
    except requests.RequestException as exc:
        print(f"SOAR webhook delivery failed: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
