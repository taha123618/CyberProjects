#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
  cat <<'EOF'
Unified Cybersecurity Home Lab CLI

Usage:
  bash scripts/lab.sh list
  bash scripts/lab.sh status
  bash scripts/lab.sh validate <lab>
  bash scripts/lab.sh up <lab>
  bash scripts/lab.sh down <lab> [--clean]
  bash scripts/lab.sh exercise <lab>

Examples:
  bash scripts/lab.sh list
  bash scripts/lab.sh validate suricata-lab
  bash scripts/lab.sh up beginner-lab
  bash scripts/lab.sh up web-app-security
  bash scripts/lab.sh exercise api-microservices-security
  bash scripts/lab.sh down suricata-lab --clean
EOF
}

resolve_lab() {
  local name="$1"
  if [[ "$name" == /* || "$name" == *".."* || ! "$name" =~ ^[A-Za-z0-9._/-]+$ ]]; then
    echo "Invalid lab name: $name" >&2
    exit 1
  fi

  if [[ -d "$ROOT/SOC-Labs/$name" && -f "$ROOT/SOC-Labs/$name/scripts/validate.sh" ]]; then
    printf 'soc|%s\n' "$ROOT/SOC-Labs/$name"
  elif [[ -d "$ROOT/SOC-Labs/Wazuh-labs/$name" && -f "$ROOT/SOC-Labs/Wazuh-labs/$name/scripts/validate.sh" ]]; then
    printf 'soc|%s\n' "$ROOT/SOC-Labs/Wazuh-labs/$name"
  elif [[ -d "$ROOT/Penetration-Testing-Labs/$name" && -f "$ROOT/Penetration-Testing-Labs/$name/README.md" && "$name" != "scripts" && "$name" != "toolkit" ]]; then
    printf 'pentest|%s\n' "$ROOT/Penetration-Testing-Labs/$name"
  else
    echo "Unknown lab: $name (run 'bash scripts/lab.sh list')" >&2
    exit 1
  fi
}

cmd="${1:-help}"
case "$cmd" in
  list)
    soc_labs=()
    while IFS= read -r v; do
      dir="$(dirname "$(dirname "$v")")"
      soc_labs+=("${dir#"$ROOT/SOC-Labs/"}")
    done < <(find "$ROOT/SOC-Labs" -mindepth 3 -maxdepth 4 -type f -path '*/scripts/validate.sh' | sort)
    echo "=== SOC-Labs (${#soc_labs[@]}) ==="
    printf '  %s\n' "${soc_labs[@]}"
    echo ""
    pentest_labs=()
    while IFS= read -r r; do
      base="$(basename "$(dirname "$r")")"
      [[ "$base" == "scripts" || "$base" == "toolkit" ]] && continue
      if [[ -f "$ROOT/Penetration-Testing-Labs/$base/docker-compose.yml" ]]; then
        pentest_labs+=("  $base  (Docker)")
      else
        pentest_labs+=("  $base  (VM/Host)")
      fi
    done < <(find "$ROOT/Penetration-Testing-Labs" -mindepth 2 -maxdepth 2 -type f -name 'README.md' | sort)
    echo "=== Penetration-Testing-Labs (${#pentest_labs[@]}) ==="
    printf '%s\n' "${pentest_labs[@]}"
    ;;
  status)
    docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
    ;;
  validate)
    lab="${2:-}"
    [[ -n "$lab" ]] || { usage >&2; exit 1; }
    resolved="$(resolve_lab "$lab")"
    kind="${resolved%%|*}"
    dir="${resolved#*|}"
    if [[ "$kind" == "soc" ]]; then
      (cd "$dir" && bash scripts/validate.sh)
    else
      bash "$ROOT/Penetration-Testing-Labs/scripts/validate-pentest-labs.sh"
    fi
    ;;
  up)
    lab="${2:-}"
    [[ -n "$lab" ]] || { usage >&2; exit 1; }
    resolved="$(resolve_lab "$lab")"
    kind="${resolved%%|*}"
    dir="${resolved#*|}"
    if [[ "$kind" == "soc" ]]; then
      (cd "$dir" && bash scripts/validate.sh && { [[ -f .env ]] || bash scripts/setup.sh; } && bash scripts/up.sh)
    else
      bash "$ROOT/Penetration-Testing-Labs/scripts/manage-lab.sh" up "$(basename "$dir")"
    fi
    ;;
  down)
    lab="${2:-}"
    flag="${3:-}"
    [[ -n "$lab" ]] || { usage >&2; exit 1; }
    resolved="$(resolve_lab "$lab")"
    kind="${resolved%%|*}"
    dir="${resolved#*|}"
    if [[ "$kind" == "soc" ]]; then
      (cd "$dir" && bash scripts/down.sh ${flag:+"$flag"})
    else
      bash "$ROOT/Penetration-Testing-Labs/scripts/manage-lab.sh" down "$(basename "$dir")"
    fi
    ;;
  exercise)
    lab="${2:-}"
    [[ -n "$lab" ]] || { usage >&2; exit 1; }
    resolved="$(resolve_lab "$lab")"
    kind="${resolved%%|*}"
    dir="${resolved#*|}"
    if [[ "$kind" == "pentest" ]]; then
      bash "$ROOT/Penetration-Testing-Labs/scripts/manage-lab.sh" exercise "$(basename "$dir")"
    else
      echo "SOC lab exercises require explicit authorization variables; see ${dir#"$ROOT/"}/README.md"
    fi
    ;;
  help|-h|--help)
    usage
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac
