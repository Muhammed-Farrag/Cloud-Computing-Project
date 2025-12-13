# EBS Snapshots and Backup Automation
# Automated backup policies for disaster recovery

# ==================== EBS Snapshot Lifecycle Policies ====================

# DLM Role for EBS Snapshots
resource "aws_iam_role" "dlm_role" {
  name = "${local.project_name}-dlm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "dlm.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# DLM Policy
resource "aws_iam_role_policy" "dlm_policy" {
  name = "${local.project_name}-dlm-policy"
  role = aws_iam_role.dlm_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateSnapshot",
          "ec2:CreateSnapshots",
          "ec2:DeleteSnapshot",
          "ec2:DescribeInstances",
          "ec2:DescribeVolumes",
          "ec2:DescribeSnapshots",
          "ec2:DescribeTags",
          "ec2:ModifySnapshotAttribute",
          "ec2:CopySnapshot"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateTags"
        ]
        Resource = [
          "arn:aws:ec2:*::snapshot/*",
          "arn:aws:ec2:*::volume/*"
        ]
      }
    ]
  })
}

# SNS Role for DLM Notifications
resource "aws_iam_role" "dlm_sns_role" {
  name = "${local.project_name}-dlm-sns-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "dlm.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# DLM SNS Policy
resource "aws_iam_role_policy" "dlm_sns_policy" {
  name = "${local.project_name}-dlm-sns-policy"
  role = aws_iam_role.dlm_sns_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.backup_notifications.arn
      }
    ]
  })
}

# SNS Topic for Backup Notifications
resource "aws_sns_topic" "backup_notifications" {
  name = "${local.project_name}-backup-notifications"

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-backup-notifications" }
  )
}

# ==================== Container Host Backup Policy ====================

# Lifecycle Policy - Container Host (Daily)
resource "aws_dlm_lifecycle_policy" "container_host_daily" {
  description        = "Daily snapshot policy for container hosts"
  execution_role_arn = aws_iam_role.dlm_role.arn
  state               = "ENABLED"

  policy_details {
    policy_type = "EBS_SNAPSHOT_MANAGEMENT"

    resource_types = ["VOLUME"]

    schedule {
      name = "daily-snapshot"

      create_rule {
        interval      = 24
        interval_unit = "HOURS"
        times         = ["03:00"]
      }

      retain_rule {
        count = 7  # Keep 7 daily snapshots (1 week)
      }

      tag_command {
        name   = "Name"
        prefix = "snapshot-container-host"
      }

      copy_tags = true
    }

    target_tags = {
      Name = "*container-host*"
      Type = "Container"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-container-host-daily-snapshots" }
  )
}

# Lifecycle Policy - Container Host (Weekly)
resource "aws_dlm_lifecycle_policy" "container_host_weekly" {
  description        = "Weekly snapshot policy for container hosts"
  execution_role_arn = aws_iam_role.dlm_role.arn
  state               = "ENABLED"

  policy_details {
    policy_type = "EBS_SNAPSHOT_MANAGEMENT"

    resource_types = ["VOLUME"]

    schedule {
      name = "weekly-snapshot"

      create_rule {
        interval      = 1
        interval_unit = "WEEKS"
        times         = ["04:00"]
        weekdays      = ["SUN"]
      }

      retain_rule {
        count = 4  # Keep 4 weekly snapshots (1 month)
      }

      tag_command {
        name   = "Name"
        prefix = "snapshot-container-host-weekly"
      }

      copy_tags = true
    }

    target_tags = {
      Name = "*container-host*"
      Type = "Container"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-container-host-weekly-snapshots" }
  )
}

# ==================== Kafka Broker Backup Policy ====================

# Lifecycle Policy - Kafka Broker (Daily)
resource "aws_dlm_lifecycle_policy" "kafka_broker_daily" {
  description        = "Daily snapshot policy for Kafka brokers"
  execution_role_arn = aws_iam_role.dlm_role.arn
  state               = "ENABLED"

  policy_details {
    policy_type = "EBS_SNAPSHOT_MANAGEMENT"

    resource_types = ["VOLUME"]

    schedule {
      name = "daily-snapshot"

      create_rule {
        interval      = 24
        interval_unit = "HOURS"
        times         = ["02:00"]
      }

      retain_rule {
        count = 14  # Keep 14 daily snapshots (2 weeks)
      }

      tag_command {
        name   = "Name"
        prefix = "snapshot-kafka-broker"
      }

      copy_tags = true
    }

    target_tags = {
      Name = "*kafka-broker*"
      Type = "Kafka"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-kafka-broker-daily-snapshots" }
  )
}

# Lifecycle Policy - Kafka Broker (Monthly)
resource "aws_dlm_lifecycle_policy" "kafka_broker_monthly" {
  description        = "Monthly snapshot policy for Kafka brokers"
  execution_role_arn = aws_iam_role.dlm_role.arn
  state               = "ENABLED"

  policy_details {
    policy_type = "EBS_SNAPSHOT_MANAGEMENT"

    resource_types = ["VOLUME"]

    schedule {
      name = "monthly-snapshot"

      create_rule {
        interval      = 1
        interval_unit = "MONTHS"
        times         = ["05:00"]
      }

      retain_rule {
        count = 12  # Keep 12 monthly snapshots (1 year)
      }

      tag_command {
        name   = "Name"
        prefix = "snapshot-kafka-broker-monthly"
      }

      copy_tags = true
    }

    target_tags = {
      Name = "*kafka-broker*"
      Type = "Kafka"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-kafka-broker-monthly-snapshots" }
  )
}

# ==================== Zookeeper Backup Policy ====================

# Lifecycle Policy - Zookeeper (Daily)
resource "aws_dlm_lifecycle_policy" "zookeeper_daily" {
  description        = "Daily snapshot policy for Zookeeper nodes"
  execution_role_arn = aws_iam_role.dlm_role.arn
  state               = "ENABLED"

  policy_details {
    policy_type = "EBS_SNAPSHOT_MANAGEMENT"

    resource_types = ["VOLUME"]

    schedule {
      name = "daily-snapshot"

      create_rule {
        interval      = 24
        interval_unit = "HOURS"
        times         = ["01:00"]
      }

      retain_rule {
        count = 7  # Keep 7 daily snapshots (1 week)
      }

      tag_command {
        name   = "Name"
        prefix = "snapshot-zookeeper"
      }

      copy_tags = true
    }

    target_tags = {
      Name = "*zookeeper*"
      Type = "Zookeeper"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-zookeeper-daily-snapshots" }
  )
}

# ==================== RDS Backup Configuration ====================

# RDS Backup Window
resource "aws_db_instance" "learning_platform_prod_backup" {
  # This extends the existing learning_platform_prod instance
  identifier            = aws_db_instance.learning_platform_prod.identifier
  backup_window         = "03:00-04:00"
  backup_retention_period = 30  # Keep backups for 30 days
  copy_tags_to_snapshot = true
  multi_az              = true
  skip_final_snapshot   = false
  final_snapshot_identifier = "${aws_db_instance.learning_platform_prod.identifier}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  # Enable automated backups
  enable_cloudwatch_logs_exports = ["postgresql"]
  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-rds-backup-config" }
  )

  depends_on = [aws_db_instance.learning_platform_prod]
}

# ==================== S3 Backup Configuration ====================

# S3 Bucket Replication Role
resource "aws_iam_role" "s3_replication_role" {
  name = "${local.project_name}-s3-replication-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# S3 Replication Policy
resource "aws_iam_role_policy" "s3_replication_policy" {
  name = "${local.project_name}-s3-replication-policy"
  role = aws_iam_role.s3_replication_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetReplicationConfiguration",
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.tts_output.arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObjectVersionForReplication",
          "s3:GetObjectVersionAcl"
        ]
        Resource = "${aws_s3_bucket.tts_output.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ReplicateObject",
          "s3:ReplicateDelete"
        ]
        Resource = "${aws_s3_bucket.backup_storage.arn}/*"
      }
    ]
  })
}

# Backup S3 Bucket
resource "aws_s3_bucket" "backup_storage" {
  bucket = "${local.project_name}-backup-storage-${data.aws_caller_identity.current.account_id}"

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-backup-storage" }
  )
}

# S3 Backup Bucket Versioning
resource "aws_s3_bucket_versioning" "backup_storage" {
  bucket = aws_s3_bucket.backup_storage.id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Backup Bucket Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "backup_storage" {
  bucket = aws_s3_bucket.backup_storage.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# ==================== Backup Notification Lambda ====================

# Lambda Role for Backup Notifications
resource "aws_iam_role" "backup_notification_lambda_role" {
  name = "${local.project_name}-backup-notification-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# Lambda Execution Policy
resource "aws_iam_role_policy_attachment" "backup_notification_lambda_basic" {
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
  role       = aws_iam_role.backup_notification_lambda_role.name
}

# Lambda SNS Publish Policy
resource "aws_iam_role_policy" "backup_notification_lambda_sns" {
  name = "${local.project_name}-backup-notification-lambda-sns-policy"
  role = aws_iam_role.backup_notification_lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.backup_notifications.arn
      }
    ]
  })
}

# Lambda Function for Backup Notifications
resource "aws_lambda_function" "backup_notification" {
  filename      = "backup_notification.zip"
  function_name = "${local.project_name}-backup-notification"
  role          = aws_iam_role.backup_notification_lambda_role.arn
  handler       = "index.handler"
  runtime       = "python3.9"
  timeout       = 60

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.backup_notifications.arn
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-backup-notification" }
  )
}

# ==================== EventBridge Rules for Backups ====================

# EventBridge Rule - DLM Snapshot Completed
resource "aws_cloudwatch_event_rule" "dlm_snapshot_completed" {
  name        = "${local.project_name}-dlm-snapshot-completed"
  description = "Capture DLM snapshot completion events"

  event_pattern = jsonencode({
    source      = ["aws.dlm"]
    detail-type = ["DLM Policy State-change Notification"]
    detail = {
      state = ["completed"]
    }
  })

  tags = local.common_tags
}

# EventBridge Target - Send to SNS
resource "aws_cloudwatch_event_target" "dlm_snapshot_sns" {
  rule     = aws_cloudwatch_event_rule.dlm_snapshot_completed.name
  arn      = aws_sns_topic.backup_notifications.arn
  role_arn = aws_iam_role.dlm_sns_role.arn
}

# EventBridge Rule - RDS Backup Completed
resource "aws_cloudwatch_event_rule" "rds_backup_completed" {
  name        = "${local.project_name}-rds-backup-completed"
  description = "Capture RDS backup completion events"

  event_pattern = jsonencode({
    source      = ["aws.rds"]
    detail-type = ["RDS DB Instance Event"]
    detail = {
      EventCategories = ["backup"]
      Message          = ["completed", "finished"]
    }
  })

  tags = local.common_tags
}

# EventBridge Target - RDS Backup to SNS
resource "aws_cloudwatch_event_target" "rds_backup_sns" {
  rule      = aws_cloudwatch_event_rule.rds_backup_completed.name
  arn       = aws_sns_topic.backup_notifications.arn
  role_arn  = aws_iam_role.dlm_sns_role.arn
}

# ==================== Backup Monitoring Alarms ====================

# CloudWatch Alarm - No Recent Snapshots
resource "aws_cloudwatch_metric_alarm" "snapshot_creation_failure" {
  alarm_name          = "${local.project_name}-snapshot-creation-failure"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "SnapshotsCreated"
  namespace           = "AWS/DLM"
  period              = 86400  # 1 day
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "Alert when no snapshots are created in 24 hours"
  treat_missing_data  = "breaching"

  alarm_actions = [aws_sns_topic.backup_notifications.arn]
}

# CloudWatch Alarm - Backup Storage Size
resource "aws_cloudwatch_metric_alarm" "backup_storage_size_high" {
  alarm_name          = "${local.project_name}-backup-storage-size-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "BucketSizeBytes"
  namespace           = "AWS/S3"
  period              = 86400  # 1 day
  statistic           = "Maximum"
  threshold           = 107374182400  # 100 GB
  alarm_description   = "Alert when backup storage size exceeds 100 GB"
  treat_missing_data  = "notBreaching"

  dimensions = {
    BucketName  = aws_s3_bucket.backup_storage.id
    StorageType = "StandardStorageType"
  }

  alarm_actions = [aws_sns_topic.backup_notifications.arn]
}

# ==================== Outputs ====================

output "backup_notification_topic_arn" {
  value       = aws_sns_topic.backup_notifications.arn
  description = "SNS topic ARN for backup notifications"
}

output "backup_storage_bucket" {
  value       = aws_s3_bucket.backup_storage.id
  description = "S3 bucket for backup storage"
}

output "dlm_policies" {
  value = {
    container_host_daily   = aws_dlm_lifecycle_policy.container_host_daily.id
    container_host_weekly  = aws_dlm_lifecycle_policy.container_host_weekly.id
    kafka_broker_daily     = aws_dlm_lifecycle_policy.kafka_broker_daily.id
    kafka_broker_monthly   = aws_dlm_lifecycle_policy.kafka_broker_monthly.id
    zookeeper_daily        = aws_dlm_lifecycle_policy.zookeeper_daily.id
  }
  description = "DLM lifecycle policy IDs"
}

output "rds_backup_retention_days" {
  value       = 30
  description = "RDS backup retention period in days"
}

output "rds_backup_window" {
  value       = "03:00-04:00"
  description = "RDS backup window"
}
