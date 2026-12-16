# Intentionally misconfigured AWS Terraform sample for Trivy / Checkov training ONLY.
# Never deploy this file to a real AWS account.

resource "aws_s3_bucket" "lab_public_logs" {
  bucket = "soc-lab-synthetic-misconfigured-bucket"
}

resource "aws_s3_bucket_public_access_block" "lab_public_logs" {
  bucket                  = aws_s3_bucket.lab_public_logs.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_security_group" "lab_open_ssh" {
  name        = "lab-open-ssh-sg"
  description = "Intentionally overly permissive SSH ingress for IaC scanner detection"

  ingress {
    description = "Unrestricted SSH (misconfiguration)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_policy" "lab_overprivileged" {
  name        = "lab-wildcard-policy"
  description = "Intentionally overprivileged wildcard IAM policy for training"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "*"
      Resource = "*"
    }]
  })
}
