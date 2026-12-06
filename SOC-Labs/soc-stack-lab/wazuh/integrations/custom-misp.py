#!/var/ossec/framework/python/bin/python3
"""Look up alert indicators in MISP. A hit is sent back to Wazuh as a new event."""
import ipaddress
import json
import os
import socket
import sys

import requests
QUEUE = "/var/ossec/queue/sockets/queue"
CA_BUNDLE = "/etc/ssl/certs/misp.crt"


def indicators(alert):
    data = alert.get("data") or {}
    syscheck = alert.get("syscheck") or {}
    eventdata = (data.get("win") or {}).get("eventdata") or {}
    found = [
        syscheck.get("sha256_after"),
        syscheck.get("sha1_after"),
        syscheck.get("md5_after"),
        eventdata.get("destinationIp"),
        data.get("srcip"),
        data.get("src_ip"),
        data.get("dstip"),
        data.get("dest_ip"),
    ]
    out = []
    for raw in found:
        if not isinstance(raw, str):
            continue
        value = raw.strip()
        if not value:
            continue
        try:
            ip = ipaddress.ip_address(value)
            # skip LAN, loopback and multicast; documentation ranges stay for testing
            lan = any(ip in ipaddress.ip_network(n) for n in
                      ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "127.0.0.0/8"))
            if lan or ip.is_multicast or ip.is_link_local or ip.is_loopback:
                continue
        except ValueError:
            pass  # not an IP, so a hash
        if value not in out:
            out.append(value)
    return out


def send(alert, event):
    agent = alert.get("agent") or {}
    agent_id = agent.get("id") or "000"
    if agent_id == "000":
        location = "misp"
    else:
        location = f"[{agent_id}] ({agent.get('name') or 'unknown'}) {agent.get('ip') or 'any'}->misp"
    with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as sock:
        sock.connect(QUEUE)
        sock.send(f"1:{location}:{json.dumps(event)}".encode())


def main():
    if len(sys.argv) < 4:
        print("Usage: custom-misp.py <alert_file> <api_key> <hook_url>", file=sys.stderr)
        sys.exit(1)
    alert_path, api_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    verify = True
    if hook_url.lower().startswith("https://"):
        if not os.path.isfile(CA_BUNDLE):
            raise RuntimeError(f"MISP CA bundle is missing: {CA_BUNDLE}")
        verify = CA_BUNDLE
    with open(alert_path) as fh:
        alert = json.load(fh)
    search_url = f"{hook_url.rstrip('/')}/attributes/restSearch"
    headers = {"Authorization": api_key, "Accept": "application/json"}
    for value in indicators(alert):
        try:
            r = requests.post(
                search_url,
                headers=headers,
                json={"returnFormat": "json", "value": value,
                      "published": True, "to_ids": True},
                verify=verify,
                timeout=10,
            )
            r.raise_for_status()
            payload = r.json()
        except (requests.RequestException, ValueError) as exc:
            print(f"MISP lookup failed for {value}: {exc}", file=sys.stderr)
            continue
        hits = (payload.get("response") or {}).get("Attribute") or []
        if not hits:
            continue
        a = hits[0]
        event = {"integration": "misp",
                 "misp": {k: a.get(k) for k in ("event_id", "category", "type", "value")}}
        if (a.get("type") or "").startswith("ip-"):
            event["srcip"] = value  # firewall-drop reads this field
        send(alert, event)


if __name__ == "__main__":
    main()
