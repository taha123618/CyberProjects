#!/usr/bin/env bash
set -euo pipefail

# Seeds synthetic LocalStack S3 and IAM objects for cloud posture auditing exercises.
awslocal s3 mb s3://lab-audit-artifacts >/dev/null 2>&1 || true
printf '{"notice":"Synthetic cloud audit training object"}\n' \
  | awslocal s3 cp - s3://lab-audit-artifacts/audit-manifest.json >/dev/null 2>&1 || true
awslocal iam create-user --user-name lab-cloud-auditor >/dev/null 2>&1 || true
awslocal iam put-user-policy \
  --user-name lab-cloud-auditor \
  --policy-name LabWildcardAuditPolicy \
  --policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:*","Resource":"*"}]}' >/dev/null 2>&1 || true
echo "Seeded LocalStack synthetic S3 bucket and IAM policy for posture review."
