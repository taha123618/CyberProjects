#!/var/ossec/framework/python/bin/python3
"""Create a TheHive alert from a Wazuh alert."""
import json
import os
from pathlib import Path
import sys
import uuid

import requests

DEFAULT_THEHIVE_KEY_FILE = "/var/ossec/etc/secrets/thehive_api_key"
DEFAULT_THEHIVE_CA_BUNDLE = "/etc/ssl/certs/thehive.crt"


def _resolve_api_key(cli_arg):
    key_file = Path(os.environ.get("THEHIVE_API_KEY_FILE", DEFAULT_THEHIVE_KEY_FILE))
    if key_file.is_file():
        secret = key_file.read_text(encoding="utf-8").strip()
        if secret:
            return secret
    env_key = os.environ.get("THEHIVE_API_KEY", "").strip()
    if env_key:
        return env_key
    if cli_arg and cli_arg != "read-from-secret-file":
        return cli_arg
    raise RuntimeError("No TheHive API key found in THEHIVE_API_KEY_FILE or environment.")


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
        "sourceRef": str(alert.get("id") or uuid.uuid4()),
        "title": f"[Wazuh L{level}] {rule.get('description', 'Security alert')}"[:500],
        "description": (f"Agent: {agent.get('name')} ({agent.get('ip')})\n\n"
                        f"```json\n{json.dumps(alert, indent=2)[:20000]}\n```"),
        "severity": _severity(level),
        "tags": tags,
        "observables": observables,
    }


def main():
    if len(sys.argv) < 4:
        print("Usage: custom-thehive.py <alert_file> <api_key_or_sentinel> <hook_url>", file=sys.stderr)
        sys.exit(1)
    alert_path, cli_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    api_key = _resolve_api_key(cli_key)
    require_tls = os.environ.get("THEHIVE_REQUIRE_TLS", "0") == "1"
    if require_tls and not hook_url.lower().startswith("https://"):
        raise RuntimeError("THEHIVE_REQUIRE_TLS=1 requires an https:// hook_url.")
    verify = True
    ca_bundle = os.environ.get("THEHIVE_CA_BUNDLE", DEFAULT_THEHIVE_CA_BUNDLE)
    if hook_url.lower().startswith("https://") and os.path.isfile(ca_bundle):
        verify = ca_bundle
    with open(alert_path, encoding="utf-8") as fh:
        alert = json.load(fh)
    try:
        r = requests.post(
            hook_url,
            json=build(alert),
            timeout=10,
            verify=verify,
            headers={"Authorization": f"Bearer {api_key}"},
        )
        r.raise_for_status()
    except requests.RequestException as exc:
        print(f"TheHive alert forwarding failed: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
