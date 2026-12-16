#!/usr/bin/env bash
set -euo pipefail

LAB="${1:-suricata-lab}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [[ "$LAB" == /* || "$LAB" == *".."* || ! "$LAB" =~ ^[A-Za-z0-9._/-]+$ ]]; then
  echo "Invalid lab identifier: $LAB" >&2
  exit 1
fi

MODE=""
DIR=""
if [[ -d "$ROOT/SOC-Labs/$LAB" && -f "$ROOT/SOC-Labs/$LAB/scripts/validate.sh" ]]; then
  MODE="soc"
  DIR="$ROOT/SOC-Labs/$LAB"
elif [[ -d "$ROOT/SOC-Labs/Wazuh-labs/$LAB" && -f "$ROOT/SOC-Labs/Wazuh-labs/$LAB/scripts/validate.sh" ]]; then
  MODE="soc"
  DIR="$ROOT/SOC-Labs/Wazuh-labs/$LAB"
elif [[ -d "$ROOT/Penetration-Testing-Labs/$LAB" && -f "$ROOT/Penetration-Testing-Labs/$LAB/docker-compose.yml" ]]; then
  MODE="pentest"
  DIR="$ROOT/Penetration-Testing-Labs/$LAB"
else
  echo "Lab not found or not a Docker-backed lab: $LAB" >&2
  exit 1
fi

cleanup() {
  if [[ "$MODE" == "soc" ]]; then
    (cd "$DIR" && bash scripts/down.sh) || true
  elif [[ "$MODE" == "pentest" ]]; then
    bash "$ROOT/Penetration-Testing-Labs/scripts/manage-lab.sh" down "$(basename "$DIR")" || true
  fi
}
trap cleanup EXIT

if [[ "$MODE" == "soc" ]]; then
  cd "$DIR"
  bash scripts/validate.sh
  [[ -f .env ]] || bash scripts/setup.sh
  bash scripts/up.sh
  for _ in $(seq 1 30); do
    if docker compose ps --services --filter "status=running" | grep -q .; then
      echo "Smoke test passed for $LAB"
      exit 0
    fi
    sleep 2
  done
else
  lab_name="$(basename "$DIR")"
  bash "$ROOT/Penetration-Testing-Labs/scripts/manage-lab.sh" up "$lab_name"
  for _ in $(seq 1 30); do
    if docker compose -f "$DIR/docker-compose.yml" ps --services --filter "status=running" | grep -q .; then
      echo "Smoke test passed for $LAB"
      exit 0
    fi
    sleep 2
  done
fi

echo "Smoke test failed for $LAB" >&2
exit 1
