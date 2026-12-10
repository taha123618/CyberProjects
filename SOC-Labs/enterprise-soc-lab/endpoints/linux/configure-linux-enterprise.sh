#!/usr/bin/env bash
# Configure an external Linux Wazuh agent with auditd syscall rules and enterprise FIM/log collection.
set -euo pipefail
cd "$(dirname "$0")"

CONF="/var/ossec/etc/ossec.conf"
[ -f "$CONF" ] || {
  echo "Wazuh Linux agent config not found at $CONF. Enroll the Linux Wazuh agent first." >&2
  exit 1
}
[ "$(id -u)" -eq 0 ] || {
  echo "Run with sudo: sudo bash $0" >&2
  exit 1
}

if command -v augenrules >/dev/null 2>&1 && [ -d /etc/audit/rules.d ]; then
  install -m 640 99-enterprise-soc.rules /etc/audit/rules.d/99-enterprise-soc.rules
  augenrules --load || true
  systemctl restart auditd 2>/dev/null || service auditd restart 2>/dev/null || true
else
  echo "auditd/augenrules not found; install auditd for syscall telemetry (execve/shadow access)." >&2
fi

python3 - "$CONF" <<'PY'
from pathlib import Path
import html
import re
import shutil
import sys
from xml.sax.saxutils import escape

config = Path(sys.argv[1])
text = config.read_text(encoding="utf-8")


def mask_comments(src: str) -> str:
    return re.sub(
        r"<!--[\s\S]*?-->",
        lambda m: "".join("\n" if ch == "\n" else " " for ch in m.group(0)),
        src,
    )


def ensure_attr(attrs: str, key: str, value: str) -> str:
    pat = re.compile(rf'(\b{re.escape(key)}\s*=\s*)(["\'])[^"\']*\2')
    if pat.search(attrs):
        return pat.sub(lambda m: f'{m.group(1)}"{value}"', attrs, count=1)
    return f'{attrs} {key}="{value}"'


masked = mask_comments(text)
if not re.search(r"<ossec_config\b[^>]*>[\s\S]*?</ossec_config>", masked):
    raise SystemExit("No <ossec_config> block found in ossec.conf.")

fim_dirs = [d for d in ("/etc", "/tmp", "/dev/shm") if Path(d).exists()]

sc_match = re.search(r"(<syscheck\b[^>]*>)([\s\S]*?)(</syscheck>)", masked)
if sc_match is not None:
    open_tag = text[sc_match.start(1):sc_match.end(1)]
    body = text[sc_match.start(2):sc_match.end(2)]
    close_tag = text[sc_match.start(3):sc_match.end(3)]
    body_masked = masked[sc_match.start(2):sc_match.end(2)]

    dis_m = re.search(r"(<disabled\b[^>]*>)([\s\S]*?)(</disabled>)", body_masked)
    if dis_m:
        if body[dis_m.start(2):dis_m.end(2)].strip().lower() == "yes":
            body = body[:dis_m.start(2)] + "no" + body[dis_m.end(2):]
    else:
        body = "\n    <disabled>no</disabled>" + body

    body_masked = mask_comments(body)
    if not re.search(r"<frequency\b[^>]*>[\s\S]*?</frequency>", body_masked):
        body = "\n    <frequency>300</frequency>" + body

    for d in fim_dirs:
        body_masked = mask_comments(body)
        found_dir = None
        for m in re.finditer(r"(<directories\b)([^>]*)(>)([\s\S]*?)(</directories>)", body_masked):
            val = html.unescape(body[m.start(4):m.end(4)].strip())
            if val == d:
                found_dir = m
                break
        if found_dir is not None:
            new_attrs = ensure_attr(ensure_attr(body[found_dir.start(2):found_dir.end(2)], "check_all", "yes"), "realtime", "yes")
            body = body[:found_dir.start(2)] + new_attrs + body[found_dir.end(2):]
        else:
            prefix = "" if body.endswith("\n") else "\n"
            body = f'{body}{prefix}    <directories check_all="yes" realtime="yes">{escape(d)}</directories>\n  '

    text = text[:sc_match.start()] + open_tag + body + close_tag + text[sc_match.end():]
else:
    dir_lines = "\n".join(
        f'    <directories check_all="yes" realtime="yes">{escape(d)}</directories>'
        for d in fim_dirs
    )
    syscheck_block = (
        "\n  <syscheck>\n"
        "    <disabled>no</disabled>\n"
        "    <frequency>300</frequency>\n"
        f"{dir_lines}\n"
        "  </syscheck>\n"
    )
    first_close = list(re.finditer(r"</ossec_config>", masked))[0]
    text = text[:first_close.start()] + syscheck_block + text[first_close.start():]

masked = mask_comments(text)
existing_locations = {
    html.unescape(loc.group(1).strip())
    for lf in re.finditer(r"<localfile\b[^>]*>[\s\S]*?</localfile>", masked)
    for loc in re.finditer(r"<location\b[^>]*>([\s\S]*?)</location>", lf.group(0))
}
missing_blocks = []
for location, log_format in (("/var/log/audit/audit.log", "audit"), ("/var/log/auth.log", "syslog")):
    if location not in existing_locations:
        missing_blocks.append(
            f"\n  <localfile>\n    <log_format>{escape(log_format)}</log_format>\n"
            f"    <location>{escape(location)}</location>\n  </localfile>\n"
        )
if missing_blocks:
    last_close = list(re.finditer(r"</ossec_config>", masked))[-1]
    text = text[:last_close.start()] + "".join(missing_blocks) + text[last_close.start():]

backup = config.with_suffix(".conf.bak")
if not backup.exists():
    shutil.copy2(config, backup)

config.write_text(text, encoding="utf-8")
print("Configured Linux enterprise auditd + FIM monitoring.")
PY

/var/ossec/bin/wazuh-agentd -t
/var/ossec/bin/wazuh-control restart
