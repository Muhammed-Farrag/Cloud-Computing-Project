# ============================================================================
# LAMBDA FUNCTIONS CONFIGURATION
# Purpose: Serverless processing for specific tasks
# Reference: Project Requirements Section 2.6
# ============================================================================

# ----------------------------------------------------------------------------
# Lambda Function Code Packages (Placeholder ZIP files)
# In production, these would be built from actual code repositories
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Lambda Code Packages
# Each Lambda function has its own Python file that gets zipped for deployment
# ----------------------------------------------------------------------------

# Document Processor Lambda Package
data "archive_file" "document_processor_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_functions/document_processor.py"
  output_path = "${path.module}/lambda_packages/document_processor.zip"
}

# Cleanup Task Lambda Package
data "archive_file" "cleanup_task_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_functions/cleanup_task.py"
  output_path = "${path.module}/lambda_packages/cleanup_task.zip"
}

# Kafka Monitor Lambda Package
data "archive_file" "kafka_monitor_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_functions/kafka_monitor.py"
  output_path = "${path.module}/lambda_packages/kafka_monitor.zip"
}

# Scaling Decision Lambda Package
data "archive_file" "scaling_decision_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_functions/scaling_decision.py"
  output_path = "${path.module}/lambda_packages/scaling_decision.zip"
}

# Audio Processor Lambda Package
data "archive_file" "audio_processor_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_functions/audio_processor.py"
  output_path = "${path.module}/lambda_packages/audio_processor.zip"
}

# ----------------------------------------------------------------------------
# 1. S3 Document Upload Processor Lambda
# Purpose: Process documents when uploaded to S3 (trigger document processing)
# Requirement: "Create Lambda function for S3 event processing"
# ----------------------------------------------------------------------------

resource "aws_lambda_function" "document_processor" {
  function_name = "${var.project_name}-document-processor"
  description   = "Processes documents uploaded to S3, triggers text extraction"
  
  filename         = data.archive_file.document_processor_zip.output_path
  source_code_hash = data.archive_file.document_processor_zip.output_base64sha256
  
  handler = "document_processor.handler"
  runtime = "python3.11"
  
  role = aws_iam_role.lambda_exec_role.arn
  
  # Free Tier: 1M requests/month, 400,000 GB-seconds compute
  memory_size = 128  # Minimum memory (MB) - cost effective
  timeout     = 30   # 30 seconds timeout
  
  environment {
    variables = {
      ENVIRONMENT    = var.environment
      PROJECT_NAME   = var.project_name
      # Reference to document reader bucket
      DOCUMENT_BUCKET = "document-reader-storage-${var.environment}"
    }
  }

  tags = {
    Name    = "${var.project_name}-document-processor"
    Service = "document-reader"
    Purpose = "S3 Event Processing"
  }
}

# S3 Event Permission - Allow S3 to invoke Lambda
resource "aws_lambda_permission" "s3_document_trigger" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.document_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = "arn:aws:s3:::document-reader-storage-${var.environment}-*"
}

# ----------------------------------------------------------------------------
# 2. Cleanup Task Lambda
# Purpose: Delete old files, archive data for cost optimization
# Requirement: "Implement Lambda for cleanup tasks"
# ----------------------------------------------------------------------------

resource "aws_lambda_function" "cleanup_task" {
  function_name = "${var.project_name}-cleanup-task"
  description   = "Scheduled cleanup of old files and data archival"
  
  filename         = data.archive_file.cleanup_task_zip.output_path
  source_code_hash = data.archive_file.cleanup_task_zip.output_base64sha256
  
  handler = "cleanup_task.handler"
  runtime = "python3.11"
  
  role = aws_iam_role.lambda_s3_cleanup_role.arn
  
  memory_size = 128
  timeout     = 300  # 5 minutes for cleanup operations
  
  environment {
    variables = {
      ENVIRONMENT       = var.environment
      RETENTION_DAYS    = "30"  # Delete files older than 30 days
      TTS_BUCKET        = "tts-service-storage-${var.environment}"
      STT_BUCKET        = "stt-service-storage-${var.environment}"
      CHAT_BUCKET       = "chat-service-storage-${var.environment}"
      DOCUMENT_BUCKET   = "document-reader-storage-${var.environment}"
      QUIZ_BUCKET       = "quiz-service-storage-${var.environment}"
    }
  }

  tags = {
    Name    = "${var.project_name}-cleanup-task"
    Service = "maintenance"
    Purpose = "Scheduled Cleanup"
  }
}

# CloudWatch Event Rule - Run cleanup daily at 2 AM UTC
resource "aws_cloudwatch_event_rule" "cleanup_schedule" {
  name                = "${var.project_name}-cleanup-schedule"
  description         = "Triggers cleanup Lambda daily"
  schedule_expression = "cron(0 2 * * ? *)"  # Daily at 2:00 AM UTC
  
  tags = {
    Name    = "${var.project_name}-cleanup-schedule"
    Purpose = "Lambda Scheduler"
  }
}

resource "aws_cloudwatch_event_target" "cleanup_target" {
  rule      = aws_cloudwatch_event_rule.cleanup_schedule.name
  target_id = "cleanup-lambda"
  arn       = aws_lambda_function.cleanup_task.arn
}

resource "aws_lambda_permission" "allow_cloudwatch_cleanup" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.cleanup_task.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.cleanup_schedule.arn
}

# ----------------------------------------------------------------------------
# 3. Kafka Consumer Monitor Lambda
# Purpose: Monitor Kafka consumer lag and health
# Requirement: "Create Lambda for Kafka consumer monitoring"
# ----------------------------------------------------------------------------

resource "aws_lambda_function" "kafka_monitor" {
  function_name = "${var.project_name}-kafka-monitor"
  description   = "Monitors Kafka consumer lag and sends alerts"
  
  filename         = data.archive_file.kafka_monitor_zip.output_path
  source_code_hash = data.archive_file.kafka_monitor_zip.output_base64sha256
  
  handler = "kafka_monitor.handler"
  runtime = "python3.11"
  
  role = aws_iam_role.lambda_exec_role.arn
  
  memory_size = 128
  timeout     = 60
  
  # VPC Configuration - Kafka is in private subnets
  vpc_config {
    subnet_ids         = aws_subnet.kafka[*].id
    security_group_ids = [aws_security_group.lambda_sg.id]
  }
  
  environment {
    variables = {
      ENVIRONMENT     = var.environment
      KAFKA_BROKERS   = join(",", [for i in range(3) : "kafka-broker-${i + 1}:9092"])
      ALERT_THRESHOLD = "1000"  # Alert if lag exceeds 1000 messages
    }
  }

  tags = {
    Name    = "${var.project_name}-kafka-monitor"
    Service = "monitoring"
    Purpose = "Kafka Monitoring"
  }
  
  depends_on = [aws_iam_role_policy_attachment.lambda_vpc_access]
}

# CloudWatch Event Rule - Monitor every 5 minutes
resource "aws_cloudwatch_event_rule" "kafka_monitor_schedule" {
  name                = "${var.project_name}-kafka-monitor-schedule"
  description         = "Triggers Kafka monitor Lambda every 5 minutes"
  schedule_expression = "rate(5 minutes)"
  
  tags = {
    Name    = "${var.project_name}-kafka-monitor-schedule"
    Purpose = "Lambda Scheduler"
  }
}

resource "aws_cloudwatch_event_target" "kafka_monitor_target" {
  rule      = aws_cloudwatch_event_rule.kafka_monitor_schedule.name
  target_id = "kafka-monitor-lambda"
  arn       = aws_lambda_function.kafka_monitor.arn
}

resource "aws_lambda_permission" "allow_cloudwatch_kafka_monitor" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.kafka_monitor.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.kafka_monitor_schedule.arn
}

# ----------------------------------------------------------------------------
# 4. Auto Scaling Decision Lambda
# Purpose: Make automated scaling decisions based on metrics
# Requirement: "Implement Lambda for automated scaling decisions"
# ----------------------------------------------------------------------------

resource "aws_lambda_function" "scaling_decision" {
  function_name = "${var.project_name}-scaling-decision"
  description   = "Analyzes metrics and triggers auto-scaling actions"
  
  filename         = data.archive_file.scaling_decision_zip.output_path
  source_code_hash = data.archive_file.scaling_decision_zip.output_base64sha256
  
  handler = "scaling_decision.handler"
  runtime = "python3.11"
  
  role = aws_iam_role.lambda_scaling_role.arn
  
  memory_size = 128
  timeout     = 60
  
  environment {
    variables = {
      ENVIRONMENT         = var.environment
      CPU_SCALE_UP        = "80"   # Scale up at 80% CPU
      CPU_SCALE_DOWN      = "30"   # Scale down at 30% CPU
      MIN_INSTANCES       = "1"
      MAX_INSTANCES       = "3"    # Limited for Free Tier
    }
  }

  tags = {
    Name    = "${var.project_name}-scaling-decision"
    Service = "autoscaling"
    Purpose = "Scaling Automation"
  }
}

# CloudWatch Event Rule - Check scaling every 5 minutes
resource "aws_cloudwatch_event_rule" "scaling_schedule" {
  name                = "${var.project_name}-scaling-schedule"
  description         = "Triggers scaling decision Lambda every 5 minutes"
  schedule_expression = "rate(5 minutes)"
  
  tags = {
    Name    = "${var.project_name}-scaling-schedule"
    Purpose = "Lambda Scheduler"
  }
}

resource "aws_cloudwatch_event_target" "scaling_target" {
  rule      = aws_cloudwatch_event_rule.scaling_schedule.name
  target_id = "scaling-decision-lambda"
  arn       = aws_lambda_function.scaling_decision.arn
}

resource "aws_lambda_permission" "allow_cloudwatch_scaling" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.scaling_decision.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.scaling_schedule.arn
}

# ----------------------------------------------------------------------------
# 5. Audio Processing Complete Notifier Lambda
# Purpose: Handle completion of TTS/STT processing
# Requirement: Part of S3 event processing for audio services
# ----------------------------------------------------------------------------

resource "aws_lambda_function" "audio_processor" {
  function_name = "${var.project_name}-audio-processor"
  description   = "Handles audio file processing completion notifications"
  
  filename         = data.archive_file.audio_processor_zip.output_path
  source_code_hash = data.archive_file.audio_processor_zip.output_base64sha256
  
  handler = "audio_processor.handler"
  runtime = "python3.11"
  
  role = aws_iam_role.lambda_exec_role.arn
  
  memory_size = 128
  timeout     = 30
  
  environment {
    variables = {
      ENVIRONMENT = var.environment
      TTS_BUCKET  = "tts-service-storage-${var.environment}"
      STT_BUCKET  = "stt-service-storage-${var.environment}"
    }
  }

  tags = {
    Name    = "${var.project_name}-audio-processor"
    Service = "audio"
    Purpose = "S3 Event Processing"
  }
}

# S3 Event Permissions for audio buckets
resource "aws_lambda_permission" "s3_tts_trigger" {
  statement_id  = "AllowS3InvokeTTS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.audio_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = "arn:aws:s3:::tts-service-storage-${var.environment}-*"
}

resource "aws_lambda_permission" "s3_stt_trigger" {
  statement_id  = "AllowS3InvokeSTT"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.audio_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = "arn:aws:s3:::stt-service-storage-${var.environment}-*"
}

# ----------------------------------------------------------------------------
# ADDITIONAL IAM ROLES FOR LAMBDA FUNCTIONS
# Following Least Privilege Principle
# ----------------------------------------------------------------------------

# Security Group for Lambda functions in VPC
resource "aws_security_group" "lambda_sg" {
  name        = "lambda-sg"
  description = "Security group for Lambda functions in VPC"
  vpc_id      = aws_vpc.main.id
  
  # Allow outbound to Kafka
  egress {
    from_port   = 9092
    to_port     = 9092
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }
  
  # Allow all outbound (for internet access via NAT)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = {
    Name = "lambda-security-group"
  }
}

# IAM Role for S3 Cleanup Lambda
resource "aws_iam_role" "lambda_s3_cleanup_role" {
  name = "lambda_s3_cleanup_role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Policy for S3 cleanup operations
resource "aws_iam_policy" "lambda_s3_cleanup_policy" {
  name = "lambda_s3_cleanup_policy"
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:GetObjectVersion",
          "s3:DeleteObjectVersion"
        ]
        Resource = [
          "arn:aws:s3:::*-service-storage-${var.environment}-*",
          "arn:aws:s3:::*-service-storage-${var.environment}-*/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_s3_cleanup_attach" {
  role       = aws_iam_role.lambda_s3_cleanup_role.name
  policy_arn = aws_iam_policy.lambda_s3_cleanup_policy.arn
}

# IAM Role for Scaling Lambda
resource "aws_iam_role" "lambda_scaling_role" {
  name = "lambda_scaling_role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Policy for scaling operations
resource "aws_iam_policy" "lambda_scaling_policy" {
  name = "lambda_scaling_policy"
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:DescribeAlarms",
          "ec2:DescribeInstances",
          "autoscaling:DescribeAutoScalingGroups",
          "autoscaling:SetDesiredCapacity"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_scaling_attach" {
  role       = aws_iam_role.lambda_scaling_role.name
  policy_arn = aws_iam_policy.lambda_scaling_policy.arn
}

# VPC Access policy for Lambda (required for VPC-enabled functions)
resource "aws_iam_role_policy_attachment" "lambda_vpc_access" {
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

# ----------------------------------------------------------------------------
# OUTPUTS
# ----------------------------------------------------------------------------

output "lambda_document_processor_arn" {
  description = "ARN of document processor Lambda"
  value       = aws_lambda_function.document_processor.arn
}

output "lambda_cleanup_task_arn" {
  description = "ARN of cleanup task Lambda"
  value       = aws_lambda_function.cleanup_task.arn
}

output "lambda_kafka_monitor_arn" {
  description = "ARN of Kafka monitor Lambda"
  value       = aws_lambda_function.kafka_monitor.arn
}

output "lambda_scaling_decision_arn" {
  description = "ARN of scaling decision Lambda"
  value       = aws_lambda_function.scaling_decision.arn
}

output "lambda_audio_processor_arn" {
  description = "ARN of audio processor Lambda"
  value       = aws_lambda_function.audio_processor.arn
}

output "lambda_functions_summary" {
  description = "Summary of all Lambda functions"
  value = {
    document_processor = aws_lambda_function.document_processor.function_name
    cleanup_task       = aws_lambda_function.cleanup_task.function_name
    kafka_monitor      = aws_lambda_function.kafka_monitor.function_name
    scaling_decision   = aws_lambda_function.scaling_decision.function_name
    audio_processor    = aws_lambda_function.audio_processor.function_name
  }
}
