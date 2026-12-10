#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
  cat <<'EOF'
Usage:
  bash scripts/manage-lab.sh up <lab>
  bash scripts/manage-lab.sh down <lab>
  bash scripts/manage-lab.sh validate
  bash scripts/manage-lab.sh exercise <lab>

Docker labs:
  reconnaissance-osint
  network-assessment
  web-app-security
  api-microservices-security
  password-security
  cloud-container-security
  digital-forensics-incident-response
  infrastructure-security
  vulnerability-reporting
EOF
}

case "${1:-}" in
  up)
    lab="${2:-}"
    compose="$ROOT/$lab/docker-compose.yml"
    test -f "$compose" || { echo "Unknown Docker lab: $lab" >&2; usage >&2; exit 1; }
    docker compose -f "$compose" config --format json |
      python3 -c '
import json, sys
config = json.load(sys.stdin)
networks = config.get("networks", {})
if not networks or any(not network.get("internal", False) for network in networks.values()):
    raise SystemExit("Refusing deployment unless every Compose network is internal.")
for service, definition in config.get("services", {}).items():
    for port in definition.get("ports", []):
        if port.get("published") and port.get("host_ip") not in {"127.0.0.1", "::1"}:
            raise SystemExit(f"Refusing non-loopback host binding for {service}: {port}")
'
    docker compose -f "$compose" up -d
    docker compose -f "$compose" ps
    ;;
  down)
    lab="${2:-}"
    compose="$ROOT/$lab/docker-compose.yml"
    test -f "$compose" || { echo "Unknown Docker lab: $lab" >&2; usage >&2; exit 1; }
    docker compose -f "$compose" down --volumes --remove-orphans
    ;;
  validate)
    bash "$ROOT/validate-pentest-labs.sh"
    ;;
  exercise)
    lab="${2:-}"
    script="$ROOT/$lab/scripts/exercise.sh"
    test -f "$script" || { echo "Unknown or unimplemented exercise: $lab" >&2; usage >&2; exit 1; }
    bash "$ROOT/scripts/manage-lab.sh" up "$lab"
    bash "$script"
    ;;
  report)
    test "${2:-}" = "vulnerability-reporting" || { usage >&2; exit 1; }
    lab="$ROOT/vulnerability-reporting"
    bash "$ROOT/scripts/manage-lab.sh" up vulnerability-reporting
    bash "$lab/scripts/audit-local.sh"
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac
