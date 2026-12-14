# Hardened AWS Terraform reference baseline verified by Trivy / Checkov in CI.

resource "aws_kms_key" "lab_logs_key" {
  description         = "KMS key for encrypted lab audit logs"
  enable_key_rotation = true
}

resource "aws_s3_bucket" "lab_private_logs" {
  bucket = "soc-lab-synthetic-hardened-bucket"
}

resource "aws_s3_bucket_versioning" "lab_private_logs" {
  bucket = aws_s3_bucket.lab_private_logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "lab_private_logs" {
  bucket = aws_s3_bucket.lab_private_logs.id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.lab_logs_key.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "lab_private_logs" {
  bucket                  = aws_s3_bucket.lab_private_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_security_group" "lab_restricted_ssh" {
  name        = "lab-restricted-ssh-sg"
  description = "Restrict SSH strictly to private management CIDR"

  ingress {
    description = "Private management jump host only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.10.0.10/32"]
  }
}

resource "aws_iam_policy" "lab_least_privilege" {
  name        = "lab-readonly-logs-policy"
  description = "Least-privilege read-only policy scoped to a single bucket"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = "${aws_s3_bucket.lab_private_logs.arn}/*"
    }]
  })
}
