#!/usr/bin/env bash
set -euo pipefail

if [[ "${LAB_CLOUD_AUTHORIZED:-}" != "I_OWN_THIS_LAB" ]]; then
  echo "Usage: LAB_CLOUD_AUTHORIZED=I_OWN_THIS_LAB bash scripts/seed-localstack.sh" >&2
  exit 1
fi

ENDPOINT="http://127.0.0.1:14566"
command -v aws >/dev/null 2>&1 || { echo "Install AWS CLI (aws) to interact with LocalStack at $ENDPOINT" >&2; exit 1; }

export AWS_ACCESS_KEY_ID="test"
export AWS_SECRET_ACCESS_KEY="test"
export AWS_DEFAULT_REGION="us-east-1"

echo "Seeding synthetic LocalStack S3 bucket at $ENDPOINT ..."
aws --endpoint-url="$ENDPOINT" s3 mb s3://lab-synthetic-audit-bucket || true
printf 'synthetic-non-secret-audit-fixture\n' | \
  aws --endpoint-url="$ENDPOINT" s3 cp - s3://lab-synthetic-audit-bucket/audit-note.txt
aws --endpoint-url="$ENDPOINT" s3 ls s3://lab-synthetic-audit-bucket/
echo "LocalStack synthetic S3 bucket seeded."
