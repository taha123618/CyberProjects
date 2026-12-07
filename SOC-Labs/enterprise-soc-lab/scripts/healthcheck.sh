#!/usr/bin/env bash
# Live operational readiness check for deployed enterprise-soc-lab services.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
check() {
  if "$@"; then
    echo "PASS $*"
  else
    echo "FAIL $*"
    fail=1
  fi
}

check_pki() {
  [ -s certs/ca/ca.crt ] && [ -s certs/soar/soar.crt ] && [ -s certs/manager/manager-client.crt ] &&
    openssl verify -CAfile certs/ca/ca.crt certs/soar/soar.crt certs/manager/manager-client.crt >/dev/null
}

check_container_running() {
  local name="$1"
  docker ps -q --filter "name=^/${name}$" --filter "status=running" | grep -q .
}

check_segmentation() {
  # Redteam container MUST NOT be able to reach the isolated SOAR internal plane
  ! docker exec "${WAZUH_ENT_REDTEAM_CONTAINER:-wazuh-ent-redteam}" \
    curl -ksS --connect-timeout 2 https://wazuh-ent-soar:8443/health >/dev/null 2>&1
}

check_soar_health() {
  docker exec "${WAZUH_ENT_SOAR_CONTAINER:-wazuh-ent-soar}" \
    python3 -c "import urllib.request; assert urllib.request.urlopen('http://127.0.0.1:8081/healthz', timeout=3).status == 200"
}

check_target_agent() {
  docker exec "${WAZUH_ENT_TARGET_CONTAINER:-wazuh-ent-target}" /var/ossec/bin/wazuh-agentd -t >/dev/null
}

check docker info
check check_pki
for ctr in wazuh-ent-target wazuh-ent-soar wazuh-ent-redteam; do
  check check_container_running "$ctr"
done
check check_soar_health
check check_segmentation
check check_target_agent

if [ "$fail" -eq 0 ]; then
  echo "Enterprise SOC live healthcheck passed."
else
  echo "Enterprise SOC live healthcheck failed." >&2
  exit 1
fi
