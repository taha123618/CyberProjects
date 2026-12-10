#!/usr/bin/env python3
"""Ingest samples/lab-ioc-bundle.json into MISP and export Suricata / CDB IOC feeds."""
import json
import os
import pathlib
import ssl
import sys
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent


def make_ssl_context() -> ssl.SSLContext:
    ca_path = ROOT / "vendor" / "misp-docker" / "ssl" / "cert.pem"
    if ca_path.exists():
        return ssl.create_default_context(cafile=str(ca_path))
    raise FileNotFoundError(f"MISP TLS certificate not found at {ca_path}. Run scripts/setup.sh first.")


def main() -> int:
    api_key = os.environ.get("MISP_API_KEY", "").strip()
    port = os.environ.get("MISP_HTTPS_PORT", "18443").strip()
    if not api_key:
        print("Set MISP_API_KEY in .env (from MISP -> Global Actions -> My Profile -> Auth keys).", file=sys.stderr)
        return 1

    bundle = json.loads((ROOT / "samples" / "lab-ioc-bundle.json").read_text(encoding="utf-8"))
    ctx = make_ssl_context()
    headers = {"Authorization": api_key, "Accept": "application/json", "Content-Type": "application/json"}

    req = urllib.request.Request(
        f"https://127.0.0.1:{port}/events/add",
        data=json.dumps(bundle).encode("utf-8"),
        headers=headers,
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, context=ctx, timeout=20) as resp:
            created = json.loads(resp.read().decode("utf-8"))
            event_id = created.get("Event", {}).get("id")
            print(f"Ingested MISP Event id={event_id}")
    except urllib.error.HTTPError as exc:
        print(f"MISP API error HTTP {exc.code}: {exc.read().decode(errors='ignore')}", file=sys.stderr)
        return 1

    out_dir = ROOT / "output"
    out_dir.mkdir(exist_ok=True)
    # Export local Wazuh CDB & Suricata rules from bundle attributes
    cdb_lines = []
    suricata_lines = []
    sid = 2000501
    for attr in bundle["Event"]["Attribute"]:
        if attr["type"] == "ip-dst":
            cdb_lines.append(f"{attr['value']}:misp_c2_ip")
            suricata_lines.append(
                f'alert ip any any -> {attr["value"]} any (msg:"MISP-LAB C2 IP {attr["value"]}"; sid:{sid}; rev:1;)'
            )
            sid += 1
        elif attr["type"] == "sha256":
            cdb_lines.append(f"{attr['value']}:misp_malicious_sha256")
    (out_dir / "wazuh-misp.cdb").write_text("\n".join(cdb_lines) + "\n", encoding="utf-8")
    (out_dir / "misp-suricata.rules").write_text("\n".join(suricata_lines) + "\n", encoding="utf-8")
    print(f"Exported feeds to {out_dir}/wazuh-misp.cdb and {out_dir}/misp-suricata.rules")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
