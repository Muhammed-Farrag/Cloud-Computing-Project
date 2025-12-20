locals {
  buckets = [
    "tts-service-storage",
    "stt-service-storage",
    "chat-service-storage",
    "document-reader-storage",
    "quiz-service-storage",
    "shared-assets"
  ]
}

resource "aws_s3_bucket" "service_buckets" {
  for_each = toset(local.buckets)
  bucket   = "${each.key}-${var.environment}-${random_id.bucket_suffix.hex}"

  tags = {
    Name    = "${each.key}"
    Service = each.key
  }
}

resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# Requirement: Enable Versioning [cite: 54]
resource "aws_s3_bucket_versioning" "versioning" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Requirement: Encryption [cite: 56] - PHASE 3: KMS encryption with service-specific keys
resource "aws_s3_bucket_server_side_encryption_configuration" "encryption" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
      kms_master_key_id = lookup(
        {
          "tts-service-storage"     = aws_kms_key.tts_s3.arn
          "stt-service-storage"     = aws_kms_key.stt_s3.arn
          "chat-service-storage"    = aws_kms_key.chat_s3.arn
          "document-reader-storage" = aws_kms_key.document_reader_s3.arn
          "quiz-service-storage"    = aws_kms_key.quiz_s3.arn
          "shared-assets"           = aws_kms_key.shared_assets.arn
        },
        each.key,
        aws_kms_key.shared_assets.arn # Fallback
      )
    }
    bucket_key_enabled = true # Enable S3 Bucket Keys for cost optimization
  }
}

# S3 Bucket Policies for EC2 Instance Access
resource "aws_s3_bucket_policy" "service_bucket_policies" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowEC2InstanceAccess"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.ec2_app_role.arn
        }
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          each.value.arn,
          "${each.value.arn}/*"
        ]
      },
      {
        Sid    = "AllowLambdaAccess"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.lambda_exec_role.arn
        }
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          each.value.arn,
          "${each.value.arn}/*"
        ]
      }
    ]
  })
}

# Lifecycle Policy: Auto-delete old versions after 30 days (cost optimization)
resource "aws_s3_bucket_lifecycle_configuration" "service_lifecycle" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id

  rule {
    id     = "delete-old-versions"
    status = "Enabled"
    filter {
      prefix = ""
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# CORS Configuration for document-reader and quiz services (web access)
resource "aws_s3_bucket_cors_configuration" "service_cors" {
  for_each = toset([
    "document-reader-storage",
    "quiz-service-storage",
    "shared-assets"
  ])

  bucket = aws_s3_bucket.service_buckets[each.key].id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

# Public Read Access for shared-assets (if needed for public documents)
resource "aws_s3_bucket_public_access_block" "block_public_access" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable bucket logging for audit trail
resource "aws_s3_bucket_logging" "service_logging" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id

  target_bucket = aws_s3_bucket.service_buckets["shared-assets"].id
  target_prefix = "logs/${each.key}/"

  depends_on = [aws_s3_bucket_policy.service_bucket_policies]
}