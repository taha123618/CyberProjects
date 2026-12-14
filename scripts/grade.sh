#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

passed=0
failed=0

run_check() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf '  [PASS] %s\n' "$label"
    passed=$((passed + 1))
  else
    printf '  [FAIL] %s\n' "$label" >&2
    failed=$((failed + 1))
  fi
}

echo "=== Cybersecurity Home Lab Self-Grader ==="

run_check "Supply-chain image pinning & loopback port registry" \
  python3 scripts/check-ports-and-pinning.py

run_check "SOC: Sigma offline telemetry hunt (sigma-yara-hunting-lab)" \
  python3 SOC-Labs/sigma-yara-hunting-lab/scripts/run-hunt.py

run_check "SOC: Wazuh advanced-lab rules & SOAR webhook unit tests" \
  python3 -m unittest discover -s SOC-Labs/Wazuh-labs/advanced-lab/tests -p 'test_*.py'

run_check "SOC: Enterprise SOC mTLS SOAR & security posture tests" \
  python3 -m unittest discover -s SOC-Labs/enterprise-soc-lab/tests -p 'test_*.py'

if [[ -x Penetration-Testing-Labs/api-microservices-security/.venv/bin/python ]]; then
  run_check "Pentest: API & Microservices BOLA/JWT/rate-limit tests" \
    Penetration-Testing-Labs/api-microservices-security/.venv/bin/python -m unittest discover \
      -s Penetration-Testing-Labs/api-microservices-security -p 'test_*.py'
elif python3 -c 'import flask' >/dev/null 2>&1; then
  run_check "Pentest: API & Microservices BOLA/JWT/rate-limit tests" \
    python3 -m unittest discover -s Penetration-Testing-Labs/api-microservices-security -p 'test_*.py'
else
  printf '  [SKIP] Pentest: API & Microservices tests (install Flask from requirements.txt)\n'
fi

run_check "Pentest: DFIR timeline reconstruction unit tests" \
  python3 -m unittest discover -s Penetration-Testing-Labs/digital-forensics-incident-response/scripts -p 'test_*.py'

run_check "Pentest: Wireless 802.11 offline posture auditor tests" \
  python3 -m unittest discover -s Penetration-Testing-Labs/wireless-security/scripts -p 'test_*.py'

run_check "Pentest: Active Directory zero-VM Kerberos/ACL graph analyzer tests" \
  python3 -m unittest discover -s Penetration-Testing-Labs/active-directory/scripts -p 'test_*.py'

run_check "Pentest: CVSS v3.1 calculator & report builder unit tests" \
  python3 -m unittest discover -s Penetration-Testing-Labs/vulnerability-reporting/scripts -p 'test_*.py'

run_check "Purple-Team: Cowrie->MISP & API->ECS bridge pipeline tests" \
  python3 -m unittest discover -s scripts/purple-team -p 'test_*.py'

run_check "NSM: Deterministic libpcap v2.4 training PCAP generator tests" \
  python3 -m unittest discover -s scripts -p 'test_generate_sample_pcap.py'

run_check "SOC: MITRE ATT&CK Navigator layer & coverage matrix integrity" \
  python3 -c '
import json, pathlib
layer = json.loads(pathlib.Path("docs/mitre-attack-layer.json").read_text(encoding="utf-8"))
assert layer["domain"] == "enterprise-attack" and len(layer["techniques"]) >= 15
assert pathlib.Path("docs/mitre-coverage.md").is_file()
'

run_check "Pentest: Cloud IaC insecure vs hardened Terraform/K8s baselines" \
  python3 -c '
import pathlib
base = pathlib.Path("Penetration-Testing-Labs/cloud-container-security")
ins_tf = (base / "insecure/insecure_aws.tf").read_text()
hrd_tf = (base / "hardened/hardened_aws.tf").read_text()
ins_k8s = (base / "insecure/insecure-pod.yaml").read_text()
hrd_k8s = (base / "hardened/hardened-pod.yaml").read_text()
assert "0.0.0.0/0" in ins_tf and "10.10.0.10/32" in hrd_tf
assert "block_public_acls       = true" in hrd_tf
assert "privileged: true" in ins_k8s and "runAsNonRoot: true" in hrd_k8s
'

echo ""
echo "Scorecard: ${passed} passed, ${failed} failed."
[[ "$failed" -eq 0 ]]
