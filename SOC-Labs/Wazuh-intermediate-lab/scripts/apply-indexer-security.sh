#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

W=vendor/wazuh-docker/single-node
container=$(cd "$W" && docker compose ps -q wazuh.indexer)
[ -n "$container" ] || {
  echo "Wazuh indexer is not running. Start it with scripts/up.sh wazuh." >&2
  exit 1
}

docker exec "$container" bash -lc '
set -euo pipefail
INSTALLATION_DIR=/usr/share/wazuh-indexer
CONFIG_DIR="$INSTALLATION_DIR/config"
CACERT="$CONFIG_DIR/certs/root-ca.pem"
KEY="$CONFIG_DIR/certs/admin-key.pem"
CERT="$CONFIG_DIR/certs/admin.pem"
export INSTALLATION_DIR CONFIG_DIR JAVA_HOME="$INSTALLATION_DIR/jdk"
export PATH="$JAVA_HOME/bin:$PATH"

ready=false
for attempt in $(seq 1 60); do
  if curl --silent --fail --cacert "$CACERT" --cert "$CERT" --key "$KEY" \
    https://localhost:9200/ >/dev/null; then
    ready=true
    break
  fi
  sleep 5
done
[ "$ready" = true ] || {
  echo "Wazuh indexer did not become ready in the expected window." >&2
  exit 1
}

bash "$INSTALLATION_DIR/plugins/opensearch-security/tools/securityadmin.sh" \
  -cd "$CONFIG_DIR/opensearch-security/" -nhnv \
  -cacert "$CACERT" -cert "$CERT" -key "$KEY" -p 9200 -icl
'
