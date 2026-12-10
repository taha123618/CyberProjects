#!/usr/bin/env bash
set -euo pipefail
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$LAB_DIR"
mkdir -p output samples/generated
[[ -f .env ]] || cp .env.example .env
chmod 600 .env

# Generate benign synthetic YARA test fixtures (non-executable plain text markers)
cat > samples/generated/benign_webshell_fixture.txt <<'EOF'
# Benign SOC YARA training fixture — NOT executable malware
SOC_LAB_SYNTHETIC_WEBSHELL_FIXTURE
EOF
cat > samples/generated/benign_cred_fixture.txt <<'EOF'
# Benign SOC YARA training fixture — NOT executable malware
SOC_LAB_CRED_DUMP_FIXTURE
EOF
echo "Sigma & YARA hunting lab initialized with benign synthetic fixtures."
