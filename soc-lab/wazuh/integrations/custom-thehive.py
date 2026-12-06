#!/var/ossec/framework/python/bin/python3
"""Create a TheHive alert from a Wazuh alert."""
import json
import sys

import requests


def build(alert):
    rule, agent = alert.get("rule", {}), alert.get("agent", {})
    level = rule.get("level", 0)
    data = alert.get("data", {})
    observables = []
    for ip in {data.get("srcip"), data.get("src_ip"), data.get("dest_ip")} - {None}:
        observables.append({"dataType": "ip", "data": ip})
    sha = alert.get("syscheck", {}).get("sha256_after")
    if sha:
        observables.append({"dataType": "hash", "data": sha})
    return {
        "type": "wazuh",
        "source": "wazuh",
        "sourceRef": str(alert.get("id")),
        "title": f"[Wazuh L{level}] {rule.get('description', 'Security alert')}"[:500],
        "description": (f"Agent: {agent.get('name')} ({agent.get('ip')})\n\n"
                        f"```json\n{json.dumps(alert, indent=2)[:20000]}\n```"),
        "severity": 4 if level >= 12 else 3 if level >= 10 else 2,
        "tags": ["wazuh", f"rule-{rule.get('id')}"],
        "observables": observables,
    }


def main():
    alert_path, api_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    with open(alert_path) as fh:
        alert = json.load(fh)
    r = requests.post(hook_url, json=build(alert), timeout=10,
                      headers={"Authorization": f"Bearer {api_key}"})
    r.raise_for_status()


if __name__ == "__main__":
    main()
