#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

bash -n scripts/*.sh lab-target/scripts/*.sh
docker compose --env-file .env.example -f docker-compose.yml config --quiet

if [ -d vendor/wazuh-docker/single-node ]; then
  cert_dir=vendor/wazuh-docker/single-node/config/wazuh_indexer_ssl_certs
  for cert in root-ca.pem admin.pem admin-key.pem wazuh.manager.pem \
    wazuh.manager-key.pem wazuh.indexer.pem wazuh.indexer-key.pem \
    wazuh.dashboard.pem wazuh.dashboard-key.pem root-ca-manager.pem; do
    test -s "$cert_dir/$cert" || {
      echo "Missing Wazuh certificate: $cert_dir/$cert" >&2
      exit 1
    }
  done
  openssl verify -CAfile "$cert_dir/root-ca.pem" \
    "$cert_dir/admin.pem" "$cert_dir/wazuh.manager.pem" \
    "$cert_dir/wazuh.indexer.pem" "$cert_dir/wazuh.dashboard.pem" \
    "$cert_dir/root-ca-manager.pem" >/dev/null

  (
    cd vendor/wazuh-docker/single-node
    docker compose config --format json | python3 -c '
import json, sys
data = json.load(sys.stdin)
ports = [p for service in data["services"].values() for p in service.get("ports", [])]
if not ports:
    raise SystemExit("No Wazuh ports were configured")
for port in ports:
    if port.get("host_ip") != "127.0.0.1":
        raise SystemExit(f"Non-loopback host binding: {port}")
print("PASS Wazuh services publish only on loopback")
'
  )
  if [ -f vendor/wazuh-docker/single-node/.wazuh-lab-configured ]; then
    if grep -Fq 'SecretPassword' vendor/wazuh-docker/single-node/docker-compose.yml ||
       grep -Fq 'MyS3cr37P450r.*-' vendor/wazuh-docker/single-node/docker-compose.yml ||
       grep -Fq 'MyS3cr37P450r.*-' vendor/wazuh-docker/single-node/config/wazuh_dashboard/wazuh.yml; then
      echo "Default Wazuh credentials remain in generated configuration." >&2
      exit 1
    fi
  fi
fi

if [ -f .env ] && grep -q '^WAZUH_ADMIN_PASSWORD=' .env &&
   ! grep -q '^WAZUH_ADMIN_PASSWORD=$' .env; then
  env_mode=$(stat -f '%Lp' .env 2>/dev/null || stat -c '%a' .env)
  [ "$env_mode" = 600 ] || {
    echo ".env must have mode 600 (found $env_mode)." >&2
    exit 1
  }
fi

test -f .env.example
test -f README.md
test -f lab-target/Dockerfile
test -f lab-target/README.md
test -f lab-target/scripts/bootstrap.sh
test -f lab-target/scripts/run-exercises.sh
test -f scripts/configure-target-agent.sh
test -f scripts/apply-indexer-security.sh

echo "Wazuh-lab repository validation passed."
