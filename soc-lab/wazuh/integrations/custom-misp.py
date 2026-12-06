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
    data = alert.get("data", {})
    found = [alert.get("syscheck", {}).get("sha256_after"),
             data.get("win", {}).get("eventdata", {}).get("destinationIp")]
    for ip in (data.get("srcip"), data.get("src_ip"), data.get("dest_ip")):
        found.append(ip)
    out = []
    for value in filter(None, found):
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
    agent = alert.get("agent", {})
    if agent.get("id", "000") == "000":
        location = "misp"
    else:
        location = f"[{agent['id']}] ({agent.get('name')}) {agent.get('ip', 'any')}->misp"
    with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as sock:
        sock.connect(QUEUE)
        sock.send(f"1:{location}:{json.dumps(event)}".encode())


def main():
    alert_path, api_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    if not os.path.isfile(CA_BUNDLE):
        raise RuntimeError(f"MISP CA bundle is missing: {CA_BUNDLE}")
    with open(alert_path) as fh:
        alert = json.load(fh)
    for value in indicators(alert):
        r = requests.post(f"{hook_url.rstrip('/')}/attributes/restSearch",
                          headers={"Authorization": api_key, "Accept": "application/json"},
                          json={"returnFormat": "json", "value": value,
                                "published": True, "to_ids": True},
                          verify=CA_BUNDLE, timeout=10)
        r.raise_for_status()
        hits = r.json().get("response", {}).get("Attribute", [])
        if not hits:
            continue
        a = hits[0]
        event = {"integration": "misp",
                 "misp": {k: a.get(k) for k in ("event_id", "category", "type", "value")}}
        if a.get("type", "").startswith("ip-"):
            event["srcip"] = value  # firewall-drop reads this field
        send(alert, event)


if __name__ == "__main__":
    main()
