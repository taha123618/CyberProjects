#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

enable_ar=0
if [ $# -gt 0 ]; then
  if [ "$#" -eq 1 ] && [ "$1" = "--active-response" ]; then
    enable_ar=1
  else
    echo "Usage: $0 [--active-response]" >&2
    exit 1
  fi
fi

if [ "$enable_ar" -eq 1 ] && [ "${WAZUH_ENT_ACTIVE_RESPONSE:-}" != "I_UNDERSTAND_THE_RISK" ]; then
  echo "Set WAZUH_ENT_ACTIVE_RESPONSE=I_UNDERSTAND_THE_RISK to enable firewall-drop active response." >&2
  exit 1
fi

[ -f .env ] || { echo "Missing .env. Run scripts/setup.sh first." >&2; exit 1; }
for req in secrets/soar_token secrets/authd.pass certs/manager/ca.crt certs/manager/manager-client.crt certs/manager/manager-client.key; do
  [ -s "$req" ] || { echo "Missing $req. Run scripts/setup.sh first." >&2; exit 1; }
done

W=vendor/wazuh-docker/single-node
CONF="$W/config/wazuh_cluster/wazuh_manager.conf"
[ -d "$W" ] || { echo "Missing $W. Run scripts/setup.sh first." >&2; exit 1; }
[ -f "$CONF" ] || { echo "Missing $CONF. Start Wazuh first with scripts/up.sh wazuh." >&2; exit 1; }
MGR=$(cd "$W" && docker compose ps -q wazuh.manager)
[ -n "$MGR" ] || { echo "Wazuh manager is not running." >&2; exit 1; }

for list_name in ioc-ips ioc-hashes; do
  docker cp "wazuh/lists/$list_name" "$MGR:/var/ossec/etc/lists/$list_name"
  docker exec "$MGR" chown root:wazuh "/var/ossec/etc/lists/$list_name"
  docker exec "$MGR" chmod 660 "/var/ossec/etc/lists/$list_name"
done

docker exec "$MGR" mkdir -p /var/ossec/etc/secrets /var/ossec/etc/certs/soar
docker cp secrets/soar_token "$MGR:/var/ossec/etc/secrets/soar_token"
docker exec "$MGR" chown root:wazuh /var/ossec/etc/secrets/soar_token
docker exec "$MGR" chmod 640 /var/ossec/etc/secrets/soar_token

docker cp secrets/authd.pass "$MGR:/var/ossec/etc/authd.pass"
docker exec "$MGR" chown root:wazuh /var/ossec/etc/authd.pass
docker exec "$MGR" chmod 640 /var/ossec/etc/authd.pass

for cert_file in ca.crt manager-client.crt manager-client.key; do
  docker cp "certs/manager/$cert_file" "$MGR:/var/ossec/etc/certs/soar/$cert_file"
  docker exec "$MGR" chown root:wazuh "/var/ossec/etc/certs/soar/$cert_file"
done
docker exec "$MGR" chmod 644 /var/ossec/etc/certs/soar/ca.crt /var/ossec/etc/certs/soar/manager-client.crt
docker exec "$MGR" chmod 640 /var/ossec/etc/certs/soar/manager-client.key

docker cp wazuh/integrations/custom-mtls-webhook.py "$MGR:/var/ossec/integrations/custom-mtls-webhook.py"
docker exec "$MGR" chown root:wazuh /var/ossec/integrations/custom-mtls-webhook.py
docker exec "$MGR" chmod 750 /var/ossec/integrations/custom-mtls-webhook.py

docker cp wazuh/rules/enterprise_rules.xml "$MGR:/var/ossec/etc/rules/enterprise_rules.xml"
docker exec "$MGR" chown wazuh:wazuh /var/ossec/etc/rules/enterprise_rules.xml
docker exec "$MGR" chmod 660 /var/ossec/etc/rules/enterprise_rules.xml

[ -f "$CONF.orig" ] || cp "$CONF" "$CONF.orig"
python3 - "$CONF.orig" "$CONF" wazuh/config/manager-enterprise.xml.tpl "$enable_ar" wazuh/config/active-response.xml <<'PY'
from pathlib import Path
import re
import sys

orig_path, conf_path, tpl_path, enable_ar, ar_path = sys.argv[1:6]
base = Path(orig_path).read_text(encoding="utf-8")
# Replace existing <auth> block rather than appending a duplicate <auth> section.
base = re.sub(r"<auth\b[^>]*>[\s\S]*?</auth>\s*", "", base)
parts = [base.rstrip(), Path(tpl_path).read_text(encoding="utf-8").strip()]
if enable_ar == "1":
    parts.append(Path(ar_path).read_text(encoding="utf-8").strip())
Path(conf_path).write_text("\n".join(parts) + "\n", encoding="utf-8")
PY
chmod 640 "$CONF" 2>/dev/null || true
(cd "$W" && docker compose restart wazuh.manager)
MGR=$(cd "$W" && docker compose ps -q wazuh.manager)
for _ in $(seq 1 30); do
  if docker exec "$MGR" grep -q "custom-mtls-webhook.py" /var/ossec/etc/ossec.conf 2>/dev/null; then
    break
  fi
  sleep 1
done
docker exec "$MGR" /var/ossec/bin/wazuh-analysisd -t
docker exec "$MGR" /var/ossec/bin/wazuh-control restart
for _ in $(seq 1 45); do
  if docker exec "$MGR" curl -sk -o /dev/null -w '%{http_code}' https://localhost:55000/security/user/authenticate 2>/dev/null | grep -qE '^(200|401)$'; then
    break
  fi
  sleep 2
done

TARGET="${WAZUH_ENT_TARGET_CONTAINER:-wazuh-ent-target}"
if docker ps -q --filter "name=^/${TARGET}$" | grep -q .; then
  if docker exec "$TARGET" test -f /var/ossec/etc/ossec.conf; then
    docker exec -i "$TARGET" python3 - <<'PY'
from pathlib import Path
import html
import re
import shutil
from xml.sax.saxutils import escape

config = Path("/var/ossec/etc/ossec.conf")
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
    raise SystemExit("No <ossec_config> block found in /var/ossec/etc/ossec.conf.")

fim_dirs = ("/etc", "/tmp", "/var/www/html")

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
            if html.unescape(body[m.start(4):m.end(4)].strip()) == d:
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
for location, log_format in (
    ("/var/log/audit/audit.log", "audit"),
    ("/var/log/auth.log", "syslog"),
    ("/var/log/nginx/access.log", "apache"),
    ("/var/log/nginx/error.log", "syslog"),
    ("/var/log/suricata/eve.json", "json"),
):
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
print("Configured enterprise target agent monitoring.")
PY
    docker exec "$TARGET" /var/ossec/bin/wazuh-agentd -t
    docker exec "$TARGET" /var/ossec/bin/wazuh-control restart
  else
    echo "Skipping $TARGET: Wazuh agent is not enrolled yet." >&2
  fi
else
  echo "Skipping $TARGET: container is not running." >&2
fi

echo "Enterprise SOC configuration complete."
