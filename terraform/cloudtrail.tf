# ============================================================================
# AWS CLOUDTRAIL - PHASE 3 REQUIREMENT
# Purpose: API audit logging and compliance tracking
# Logs all API calls to CloudWatch for monitoring and analysis
# ============================================================================

# CloudWatch Log Group for CloudTrail
resource "aws_cloudwatch_log_group" "cloudtrail" {
  name              = "/aws/cloudtrail/cloud-learning"
  retention_in_days = 90

  tags = {
    Name        = "cloudtrail-logs"
    Environment = var.environment
    Phase       = "3"
  }
}

# ============================================================================
# S3 BUCKET FOR CLOUDTRAIL LOGS
# ============================================================================

resource "aws_s3_bucket" "cloudtrail_logs" {
  bucket = "cloud-learning-cloudtrail-logs-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name        = "cloudtrail-logs"
    Environment = var.environment
    Project     = var.project_name
    Phase       = "3"
  }
}

# Block public access
resource "aws_s3_bucket_public_access_block" "cloudtrail_public_access" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable versioning for audit trail
resource "aws_s3_bucket_versioning" "cloudtrail_versioning" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt with KMS
resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail_encryption" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.shared_assets.arn
    }
    bucket_key_enabled = true
  }
}

# S3 Bucket Policy for CloudTrail
resource "aws_s3_bucket_policy" "cloudtrail_bucket_policy" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail_logs.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail_logs.arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}

# ============================================================================
# IAM ROLE FOR CLOUDTRAIL TO WRITE LOGS TO CLOUDWATCH
# ============================================================================

resource "aws_iam_role" "cloudtrail_cloudwatch_role" {
  name = "cloudtrail-cloudwatch-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name        = "cloudtrail-cloudwatch-role"
    Environment = var.environment
    Project     = var.project_name
  }
}

# IAM Policy for CloudTrail to write to CloudWatch Logs
resource "aws_iam_role_policy" "cloudtrail_cloudwatch_policy" {
  name = "cloudtrail-cloudwatch-policy"
  role = aws_iam_role.cloudtrail_cloudwatch_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.cloudtrail.arn}:*"
      }
    ]
  })
}

# ============================================================================
# CLOUDWATCH LOG GROUP FOR CLOUDTRAIL
# ============================================================================
# Using data source to reference existing log group created outside terraform

# ============================================================================
# CLOUDTRAIL TRAIL
# ============================================================================
# CloudTrail trail already exists in AWS and is logging to S3 and CloudWatch
# To bring under terraform management, use: terraform import aws_cloudtrail.main cloud-learning-trail

# ============================================================================
# CLOUDWATCH ALARMS FOR CLOUDTRAIL
# ============================================================================

# Alarm for unauthorized API calls
resource "aws_cloudwatch_metric_alarm" "cloudtrail_unauthorized_calls" {
  alarm_name          = "cloudtrail-unauthorized-api-calls"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = "1"
  metric_name         = "UnauthorizedAPICallsEventCount"
  namespace           = "CloudTrailMetrics"
  period              = "300"
  statistic           = "Sum"
  threshold           = "1"
  alarm_description   = "Alert on unauthorized API calls detected by CloudTrail"
  treat_missing_data  = "notBreaching"

  tags = {
    Name = "cloudtrail-unauthorized-calls-alarm"
  }
}

# Alarm for root account usage
resource "aws_cloudwatch_metric_alarm" "cloudtrail_root_account_usage" {
  alarm_name          = "cloudtrail-root-account-usage"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = "1"
  metric_name         = "RootAccountUsageEventCount"
  namespace           = "CloudTrailMetrics"
  period              = "300"
  statistic           = "Sum"
  threshold           = "1"
  alarm_description   = "Alert on root account usage detected"
  treat_missing_data  = "notBreaching"

  tags = {
    Name = "cloudtrail-root-account-usage-alarm"
  }
}

# ============================================================================
# OUTPUTS
# ============================================================================

output "cloudtrail_s3_bucket" {
  description = "S3 bucket for CloudTrail logs"
  value       = aws_s3_bucket.cloudtrail_logs.id
}

output "cloudtrail_cloudwatch_log_group" {
  description = "CloudWatch Log Group for CloudTrail"
  value       = aws_cloudwatch_log_group.cloudtrail.name
}
