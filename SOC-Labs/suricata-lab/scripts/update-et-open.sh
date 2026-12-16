#!/usr/bin/env bash
set -euo pipefail

# Helper to pull Emerging Threats Open (ET Open) rules inside the running Suricata container.
# Requires outbound Internet access from a temporary rule-update container (disabled by default on isolated bridges).
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"

mkdir -p rules/et-open
docker run --rm \
  -v "${LAB_DIR}/rules/et-open:/var/lib/suricata/rules" \
  jasonish/suricata:8.0.1 \
  suricata-update --no-test --output /var/lib/suricata/rules
echo "Downloaded ET Open rules to ${LAB_DIR}/rules/et-open/suricata.rules"
