#!/var/ossec/framework/python/bin/python3
"""Forward high-severity Wazuh alerts to the enterprise mTLS SOAR webhook."""
import json
import os
from pathlib import Path
import random
import sys
import time
import urllib.error
import urllib.request

try:
    import requests
except ImportError:  # pragma: no cover - stdlib fallback outside Wazuh Python
    requests = None

DEFAULT_TOKEN_FILE = "/var/ossec/etc/secrets/soar_token"
DEFAULT_CA_CERT = "/var/ossec/etc/certs/soar/ca.crt"
DEFAULT_CLIENT_CERT = "/var/ossec/etc/certs/soar/manager-client.crt"
DEFAULT_CLIENT_KEY = "/var/ossec/etc/certs/soar/manager-client.key"


def _severity(level):
    if level >= 12:
        return "critical"
    if level >= 10:
        return "high"
    if level >= 7:
        return "medium"
    return "low"


def _parse_sysmon_hashes(raw_hashes):
    parsed = {}
    if not isinstance(raw_hashes, str):
        return parsed
    mapping = {"SHA256": "sha256_after", "SHA1": "sha1_after", "MD5": "md5_after"}
    for part in raw_hashes.split(","):
        if "=" not in part:
            continue
        algo, digest = part.split("=", 1)
        key = mapping.get(algo.strip().upper())
        if key and digest.strip():
            parsed[key] = digest.strip()
    return parsed


def build_payload(alert):
    rule = alert.get("rule") or {}
    agent = alert.get("agent") or {}
    data = alert.get("data") or {}
    syscheck = alert.get("syscheck") or {}
    win = data.get("win") if isinstance(data.get("win"), dict) else {}
    eventdata = win.get("eventdata") if isinstance(win.get("eventdata"), dict) else {}
    audit = data.get("audit") if isinstance(data.get("audit"), dict) else {}

    try:
        level = int(rule.get("level", 0) or 0)
    except (TypeError, ValueError):
        level = 0

    ips = sorted({
        ip.strip()
        for ip in (
            data.get("srcip"),
            data.get("src_ip"),
            data.get("dstip"),
            data.get("dest_ip"),
            eventdata.get("sourceIp"),
            eventdata.get("destinationIp"),
        )
        if isinstance(ip, str) and ip.strip()
    })

    hashes = _parse_sysmon_hashes(eventdata.get("hashes"))
    for k in ("sha256_after", "sha1_after", "md5_after"):
        val = syscheck.get(k)
        if isinstance(val, str) and val.strip():
            hashes[k] = val.strip()

    audit_file = audit.get("file") if isinstance(audit.get("file"), dict) else {}
    path = (
        syscheck.get("path")
        or eventdata.get("image")
        or eventdata.get("targetImage")
        or audit.get("exe")
        or audit_file.get("name")
    )
    observables = {
        "ips": ips,
        "hashes": hashes,
        "path": path,
    }
    if isinstance(eventdata.get("commandLine"), str) and eventdata["commandLine"].strip():
        observables["command_line"] = eventdata["commandLine"].strip()
    elif isinstance(audit.get("execve"), dict):
        observables["command_line"] = " ".join(
            str(v) for v in audit["execve"].values() if isinstance(v, str)
        )
    if isinstance(eventdata.get("targetObject"), str) and eventdata["targetObject"].strip():
        observables["registry_key"] = eventdata["targetObject"].strip()
    if isinstance(audit.get("key"), str) and audit["key"].strip():
        observables["audit_key"] = audit["key"].strip()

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
        "observables": observables,
    }


def _resolve_token(cli_arg):
    token_file = Path(os.environ.get("SOAR_TOKEN_FILE", DEFAULT_TOKEN_FILE))
    if token_file.is_file():
        secret = token_file.read_text(encoding="utf-8").strip()
        if secret:
            return secret
    env_tok = os.environ.get("SOAR_WEBHOOK_TOKEN", "").strip()
    if env_tok:
        return env_tok
    if cli_arg and cli_arg != "read-from-secret-file":
        return cli_arg
    raise RuntimeError("No SOAR bearer token found in SOAR_TOKEN_FILE or environment.")


def main():
    if len(sys.argv) < 4:
        print("Usage: custom-mtls-webhook.py <alert_file> <api_key_or_sentinel> <hook_url>", file=sys.stderr)
        sys.exit(1)

    alert_path, cli_key, hook_url = sys.argv[1], sys.argv[2], sys.argv[3]
    api_key = _resolve_token(cli_key)
    ca_cert = os.environ.get("SOAR_CA_CERT", DEFAULT_CA_CERT)
    client_cert = os.environ.get("SOAR_CLIENT_CERT", DEFAULT_CLIENT_CERT)
    client_key = os.environ.get("SOAR_CLIENT_KEY", DEFAULT_CLIENT_KEY)

    with open(alert_path, encoding="utf-8") as fh:
        alert = json.load(fh)

    body = build_payload(alert)
    headers = {"Authorization": f"Bearer {api_key}", "Content-Type": "application/json"}
    retry_statuses = {429, 502, 503, 504}
    last_exc = None
    for attempt in range(3):
        try:
            if requests is not None:
                resp = requests.post(
                    hook_url,
                    json=body,
                    headers=headers,
                    verify=ca_cert,
                    cert=(client_cert, client_key),
                    timeout=10,
                )
                if resp.status_code in retry_statuses and attempt < 2:
                    time.sleep((0.5 * (2 ** attempt)) + random.uniform(0.05, 0.25))
                    continue
                resp.raise_for_status()
            else:
                import ssl

                ctx = ssl.create_default_context(cafile=ca_cert)
                ctx.load_cert_chain(certfile=client_cert, keyfile=client_key)
                req = urllib.request.Request(
                    hook_url,
                    data=json.dumps(body).encode("utf-8"),
                    headers=headers,
                    method="POST",
                )
                opener = urllib.request.build_opener(
                    urllib.request.ProxyHandler({}),
                    urllib.request.HTTPSHandler(context=ctx),
                )
                with opener.open(req, timeout=10) as resp:
                    if resp.status in retry_statuses and attempt < 2:
                        time.sleep((0.5 * (2 ** attempt)) + random.uniform(0.05, 0.25))
                        continue
                    if resp.status >= 400:
                        raise RuntimeError(f"HTTP {resp.status}")
            return
        except urllib.error.HTTPError as exc:
            last_exc = exc
            if exc.code in retry_statuses and attempt < 2:
                time.sleep((0.5 * (2 ** attempt)) + random.uniform(0.05, 0.25))
                continue
            break
        except Exception as exc:
            last_exc = exc
            resp_code = getattr(getattr(exc, "response", None), "status_code", None)
            if (resp_code is None or resp_code in retry_statuses) and attempt < 2:
                time.sleep((0.5 * (2 ** attempt)) + random.uniform(0.05, 0.25))
                continue
            break
    print(f"Enterprise mTLS SOAR delivery failed: {last_exc}", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
