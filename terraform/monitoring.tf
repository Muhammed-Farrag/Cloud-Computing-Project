# CloudWatch Monitoring and Alarms
# Comprehensive monitoring for all AWS resources

# ==================== EC2 Alarms ====================

# Container Host CPU High
resource "aws_cloudwatch_metric_alarm" "container_host_cpu_high" {
  alarm_name          = "${local.project_name}-container-host-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Alert when container host CPU exceeds 80%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.container_host_1.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Container Host Status Check
resource "aws_cloudwatch_metric_alarm" "container_host_status_check" {
  alarm_name          = "${local.project_name}-container-host-status-check"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "StatusCheckFailed"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 1
  alarm_description   = "Alert when container host status check fails"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.container_host_1.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Container Host Network In
resource "aws_cloudwatch_metric_alarm" "container_host_network_in_high" {
  alarm_name          = "${local.project_name}-container-host-network-in-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "NetworkIn"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 1000000000  # 1 GB
  alarm_description   = "Alert when container host network in exceeds 1 GB"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.container_host_1.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Kafka Broker Status Check
resource "aws_cloudwatch_metric_alarm" "kafka_broker_status_check" {
  alarm_name          = "${local.project_name}-kafka-broker-status-check"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "StatusCheckFailed"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 1
  alarm_description   = "Alert when Kafka broker status check fails"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = aws_instance.kafka_broker_1.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ==================== RDS Alarms ====================

# RDS CPU Utilization High
resource "aws_cloudwatch_metric_alarm" "rds_cpu_high" {
  alarm_name          = "${local.project_name}-rds-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 85
  alarm_description   = "Alert when RDS CPU exceeds 85%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.learning_platform_prod.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# RDS Database Connections High
resource "aws_cloudwatch_metric_alarm" "rds_database_connections_high" {
  alarm_name          = "${local.project_name}-rds-connections-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Alert when RDS database connections exceed 80"
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.learning_platform_prod.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# RDS Disk Space Free Low
resource "aws_cloudwatch_metric_alarm" "rds_free_storage_space_low" {
  alarm_name          = "${local.project_name}-rds-free-storage-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 1073741824  # 1 GB
  alarm_description   = "Alert when RDS free storage space is less than 1 GB"
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.learning_platform_prod.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# RDS Read Latency High
resource "aws_cloudwatch_metric_alarm" "rds_read_latency_high" {
  alarm_name          = "${local.project_name}-rds-read-latency-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "ReadLatency"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 10  # 10 milliseconds
  alarm_description   = "Alert when RDS read latency exceeds 10ms"
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.learning_platform_prod.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# RDS Write Latency High
resource "aws_cloudwatch_metric_alarm" "rds_write_latency_high" {
  alarm_name          = "${local.project_name}-rds-write-latency-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "WriteLatency"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 15  # 15 milliseconds
  alarm_description   = "Alert when RDS write latency exceeds 15ms"
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.learning_platform_prod.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ==================== ALB Alarms ====================

# ALB Target Unhealthy
resource "aws_cloudwatch_metric_alarm" "alb_unhealthy_host_count" {
  alarm_name          = "${local.project_name}-alb-unhealthy-hosts"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Average"
  threshold           = 1
  alarm_description   = "Alert when ALB has unhealthy targets"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
    TargetGroup  = aws_lb_target_group.tts.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ALB Request Count High
resource "aws_cloudwatch_metric_alarm" "alb_request_count_high" {
  alarm_name          = "${local.project_name}-alb-request-count-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "RequestCount"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10000
  alarm_description   = "Alert when ALB request count exceeds 10000"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ALB Target Response Time High
resource "aws_cloudwatch_metric_alarm" "alb_response_time_high" {
  alarm_name          = "${local.project_name}-alb-response-time-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Average"
  threshold           = 2  # 2 seconds
  alarm_description   = "Alert when ALB target response time exceeds 2 seconds"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ALB HTTP 5XX Error Count High
resource "aws_cloudwatch_metric_alarm" "alb_5xx_errors_high" {
  alarm_name          = "${local.project_name}-alb-5xx-errors-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "Alert when ALB 5XX errors exceed 10"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ==================== S3 Alarms ====================

# S3 Bucket Size High
resource "aws_cloudwatch_metric_alarm" "s3_bucket_size_high" {
  alarm_name          = "${local.project_name}-s3-bucket-size-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "BucketSizeBytes"
  namespace           = "AWS/S3"
  period              = 86400  # 1 day
  statistic           = "Maximum"
  threshold           = 10737418240  # 10 GB
  alarm_description   = "Alert when S3 bucket size exceeds 10 GB"
  treat_missing_data  = "notBreaching"

  dimensions = {
    BucketName = aws_s3_bucket.tts_output.id
    StorageType = "StandardStorageType"
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ==================== Lambda Alarms ====================

# Lambda Function Errors
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${local.project_name}-lambda-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 5
  alarm_description   = "Alert when Lambda function errors exceed 5"
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = aws_lambda_function.document_processor.function_name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Lambda Function Duration High
resource "aws_cloudwatch_metric_alarm" "lambda_duration_high" {
  alarm_name          = "${local.project_name}-lambda-duration-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "Duration"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Average"
  threshold           = 30000  # 30 seconds
  alarm_description   = "Alert when Lambda function duration exceeds 30 seconds"
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = aws_lambda_function.document_processor.function_name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Lambda Throttles
resource "aws_cloudwatch_metric_alarm" "lambda_throttles" {
  alarm_name          = "${local.project_name}-lambda-throttles"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "Throttles"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "Alert when Lambda function is throttled"
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = aws_lambda_function.document_processor.function_name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ==================== VPC/Network Alarms ====================

# VPC Network ACL Changes
resource "aws_cloudwatch_event_rule" "nacl_changes" {
  name        = "${local.project_name}-nacl-changes"
  description = "Capture Network ACL changes"

  event_pattern = jsonencode({
    source      = ["aws.ec2"]
    detail-type = ["AWS API Call via CloudTrail"]
    detail = {
      eventName = [
        "CreateNetworkAcl",
        "CreateNetworkAclEntry",
        "DeleteNetworkAcl",
        "DeleteNetworkAclEntry",
        "ReplaceNetworkAclEntry"
      ]
    }
  })
}

# SNS Topic for Alerts
resource "aws_sns_topic" "alerts" {
  name = "${local.project_name}-alerts"

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-alerts" }
  )
}

# SNS Topic Policy
resource "aws_sns_topic_policy" "alerts" {
  arn = aws_sns_topic.alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudwatch.amazonaws.com"
        }
        Action = [
          "SNS:Publish"
        ]
        Resource = aws_sns_topic.alerts.arn
      }
    ]
  })
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "learning_platform" {
  name              = "/aws/learning-platform/${local.project_name}"
  retention_in_days = 30

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-logs" }
  )
}

# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "learning_platform" {
  dashboard_name = "${local.project_name}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", { stat = "Average" }],
            ["AWS/RDS", "CPUUtilization", { stat = "Average" }],
            ["AWS/ApplicationELB", "TargetResponseTime", { stat = "Average" }],
            ["AWS/Lambda", "Duration", { stat = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = var.aws_region
          title  = "Infrastructure Health"
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", { stat = "Sum" }],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", { stat = "Sum" }],
            ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", { stat = "Sum" }]
          ]
          period = 300
          stat   = "Sum"
          region = var.aws_region
          title  = "ALB Traffic"
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/RDS", "DatabaseConnections", { stat = "Average" }],
            ["AWS/RDS", "ReadLatency", { stat = "Average" }],
            ["AWS/RDS", "WriteLatency", { stat = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = var.aws_region
          title  = "Database Performance"
        }
      }
    ]
  })
}

# Output SNS Topic ARN
output "sns_alerts_topic_arn" {
  value       = aws_sns_topic.alerts.arn
  description = "SNS topic ARN for alerts"
}

# Output CloudWatch Log Group
output "cloudwatch_log_group_name" {
  value       = aws_cloudwatch_log_group.learning_platform.name
  description = "CloudWatch log group name"
}

# Output CloudWatch Dashboard URL
output "cloudwatch_dashboard_url" {
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.learning_platform.dashboard_name}"
  description = "CloudWatch dashboard URL"
}
