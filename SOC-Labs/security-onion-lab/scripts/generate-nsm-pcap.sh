#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

if [[ "${1:-}" != "--yes" || "${SO_LAB_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]]; then
  echo "Usage: SO_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/generate-nsm-pcap.sh --yes" >&2
  exit 1
fi

echo "[1/3] Generating simulated C2 beacon traffic (SID 2000701)"
docker exec so-lab-traffic-gen curl -s -o /dev/null -A "so-lab-beacon/1.0" "http://nsm-victim-web/so-lab-beacon?host=lab01" || true
echo "[2/3] Generating path traversal traffic (SID 2000702)"
docker exec so-lab-traffic-gen curl -s -o /dev/null --path-as-is "http://nsm-victim-web/../../etc/passwd" || true
echo "[3/3] Generating baseline normal HTTP traffic"
docker exec so-lab-traffic-gen curl -s -o /dev/null "http://nsm-victim-web/" || true

sleep 1
ls -lh pcaps/so-lab-exercise.pcap
echo "Import into Security Onion VM with: sudo so-import-pcap /tmp/so-lab-exercise.pcap"
