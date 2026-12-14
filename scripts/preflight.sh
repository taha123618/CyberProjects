#!/usr/bin/env bash
set -euo pipefail

echo "=== Cybersecurity Home Lab Host Pre-Flight Check ==="

os_name="$(uname -s)"
arch="$(uname -m)"
echo "Host OS:       ${os_name} (${arch})"

if [[ "$os_name" == "Darwin" ]]; then
  mem_bytes="$(sysctl -n hw.memsize 2>/dev/null || echo 0)"
  mem_gb=$((mem_bytes / 1024 / 1024 / 1024))
  cpus="$(sysctl -n hw.ncpu 2>/dev/null || echo 0)"
else
  mem_kb="$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)"
  mem_gb=$((mem_kb / 1024 / 1024))
  cpus="$(nproc 2>/dev/null || echo 0)"
fi
free_gb="$(df -Pk . | awk 'NR==2 {printf "%d", $4 / 1024 / 1024}')"
echo "Resources:     ${cpus} CPU cores | ${mem_gb} GB RAM | ${free_gb} GB free disk"

if [[ "$mem_gb" -ge 16 ]]; then
  echo "Profile fit:   large (all standalone + full stacks + VMs)"
elif [[ "$mem_gb" -ge 8 ]]; then
  echo "Profile fit:   medium (Wazuh tiers + standalone labs, one at a time)"
else
  echo "Profile fit:   small (lightweight single-tool Docker & offline labs)"
fi

check_tool() {
  local bin="$1"
  if command -v "$bin" >/dev/null 2>&1; then
    printf '  [OK]   %s (%s)\n' "$bin" "$(command -v "$bin")"
  else
    printf '  [MISS] %s not found in PATH\n' "$bin"
  fi
}

echo ""
echo "Toolchain:"
check_tool docker
check_tool python3
check_tool openssl
check_tool git

if command -v docker >/dev/null 2>&1; then
  if docker compose version >/dev/null 2>&1; then
    printf '  [OK]   docker compose (%s)\n' "$(docker compose version --short 2>/dev/null || echo v2)"
  else
    printf '  [MISS] docker compose v2 plugin unavailable\n'
  fi
  if docker info >/dev/null 2>&1; then
    printf '  [OK]   Docker daemon is running\n'
  else
    printf '  [WARN] Docker daemon is stopped (start Docker Desktop / dockerd before running container labs)\n'
  fi
fi

if [[ "$os_name" == "Linux" ]]; then
  mm="$(sysctl -n vm.max_map_count 2>/dev/null || echo 0)"
  if [[ "$mm" -ge 262144 ]]; then
    printf '  [OK]   vm.max_map_count=%s\n' "$mm"
  else
    printf '  [WARN] vm.max_map_count=%s (Elasticsearch/Wazuh require >= 262144)\n' "$mm"
  fi
fi

echo ""
echo "Key Loopback Port Availability (127.0.0.1):"
python3 - <<'PY'
import socket

ports = [
    (443, "Wazuh Dashboard"),
    (2222, "Cowrie Honeypot"),
    (3000, "OWASP Juice Shop"),
    (15601, "Elastic Kibana"),
    (15636, "Suricata EveBox"),
    (18090, "API Microservices"),
    (18543, "MISP HTTPS"),
    (18889, "Velociraptor GUI"),
    (19000, "TheHive"),
]
for port, label in ports:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.settimeout(0.2)
        in_use = s.connect_ex(("127.0.0.1", port)) == 0
    state = "IN USE" if in_use else "FREE  "
    print(f"  [{state}] 127.0.0.1:{port:<5d} ({label})")
PY
