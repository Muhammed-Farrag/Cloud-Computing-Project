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
    Name = "${each.key}"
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

# Requirement: Encryption [cite: 56]
resource "aws_s3_bucket_server_side_encryption_configuration" "encryption" {
  for_each = aws_s3_bucket.service_buckets
  bucket   = each.value.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}