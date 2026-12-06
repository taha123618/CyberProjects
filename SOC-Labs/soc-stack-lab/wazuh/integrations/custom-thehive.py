#!/var/ossec/framework/python/bin/python3
"""Create a TheHive alert from a Wazuh alert."""
import json
import sys

import requests


def _severity(level):
    if level >= 12:
        return 4
    if level >= 10:
        return 3
    if level >= 7:
        return 2
    return 1


def build(alert):
    rule = alert.get("rule") or {}
    agent = alert.get("agent") or {}
    data = alert.get("data") or {}
    syscheck = alert.get("syscheck") or {}
    eventdata = (data.get("win") or {}).get("eventdata") or {}
    try:
        level = int(rule.get("level", 0) or 0)
    except (TypeError, ValueError):
        level = 0
    observables = []
    ips = {
        ip.strip()
        for ip in (
            data.get("srcip"),
            data.get("src_ip"),
            data.get("dstip"),
            data.get("dest_ip"),
            eventdata.get("destinationIp"),
        )
        if isinstance(ip, str) and ip.strip()
    }
    for ip in sorted(ips):
        observables.append({"dataType": "ip", "data": ip})
    seen_hashes = set()
    for field in ("sha256_after", "sha1_after", "md5_after"):
        digest = syscheck.get(field)
        if isinstance(digest, str) and digest.strip() and digest.strip() not in seen_hashes:
            seen_hashes.add(digest.strip())
            observables.append({"dataType": "hash", "data": digest.strip()})
    tags = ["wazuh"]
    if rule.get("id"):
        tags.append(f"rule-{rule.get('id')}")
    return {
        "type": "wazuh",
        "source": "wazuh",
        "sourceRef": str(alert.get("id") or alert.get("timestamp") or "unknown"),
        "title": f"[Wazuh L{level}] {rule.get('description', 'Security alert')}"[:500],
        "description": (f"Agent: {agent.get('name')} ({agent.get('ip')})\n\n"
                        f"```json\n{json.dumps(alert, indent=2)[:20000]}\n```"),
        "severity": _severity(level),
        "tags": tags,
        "observables": observables,
    }


def main():
    if len(sys.argv) < 4:
        print("Usage: custom-thehive.py <alert_file> <api_key> <hook_url>", file=sys.stderr)
        sys.exit(1)
    alert_path, api_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    with open(alert_path) as fh:
        alert = json.load(fh)
    try:
        r = requests.post(
            hook_url,
            json=build(alert),
            timeout=10,
            headers={"Authorization": f"Bearer {api_key}"},
        )
        r.raise_for_status()
    except requests.RequestException as exc:
        print(f"TheHive alert forwarding failed: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
