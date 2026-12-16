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
  bash scripts/manage-lab.sh report vulnerability-reporting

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

validate_lab_name() {
  local lab="$1"
  if [[ ! "$lab" =~ ^[a-z0-9-]+$ ]]; then
    echo "Invalid lab name: $lab" >&2
    usage >&2
    exit 1
  fi
}

case "${1:-}" in
  up)
    lab="${2:-}"
    validate_lab_name "$lab"
    compose="$ROOT/$lab/docker-compose.yml"
    test -f "$compose" || { echo "Unknown Docker lab: $lab" >&2; usage >&2; exit 1; }
    # Shared safety check: loopback-only ports, internal assessment plane, and
    # masquerade-disabled edge bridges for publishing those loopback ports.
    python3 "$ROOT/scripts/check-compose-safety.py" "$compose"
    docker compose -f "$compose" up -d
    docker compose -f "$compose" ps
    ;;
  down)
    lab="${2:-}"
    validate_lab_name "$lab"
    compose="$ROOT/$lab/docker-compose.yml"
    test -f "$compose" || { echo "Unknown Docker lab: $lab" >&2; usage >&2; exit 1; }
    docker compose -f "$compose" down --volumes --remove-orphans
    ;;
  validate)
    bash "$ROOT/scripts/validate-pentest-labs.sh"
    ;;
  exercise)
    lab="${2:-}"
    validate_lab_name "$lab"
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
