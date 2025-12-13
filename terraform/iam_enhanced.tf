# ============================================================================
# ENHANCED IAM CONFIGURATION - PHASE 1 & 2 COMPLETION
# Implements missing IAM users, groups, MFA, service accounts, and policies
# ============================================================================

# ============================================================================
# 1. IAM USERS FOR DEVELOPERS & ADMINISTRATORS
# ============================================================================

# Admin User - Full AWS Access
resource "aws_iam_user" "admin_user" {
  name = "cloud-learning-admin"
  tags = {
    Environment = "production"
    Role        = "Administrator"
    Project     = "cloud-learning-platform"
  }
}

# Developer User - Limited Access (S3, EC2, RDS, CloudWatch)
resource "aws_iam_user" "developer_user" {
  name = "cloud-learning-developer"
  tags = {
    Environment = "production"
    Role        = "Developer"
    Project     = "cloud-learning-platform"
  }
}

# DevOps User - Infrastructure Management
resource "aws_iam_user" "devops_user" {
  name = "cloud-learning-devops"
  tags = {
    Environment = "production"
    Role        = "DevOps"
    Project     = "cloud-learning-platform"
  }
}

# Operations User - Monitoring & Maintenance
resource "aws_iam_user" "operations_user" {
  name = "cloud-learning-operations"
  tags = {
    Environment = "production"
    Role        = "Operations"
    Project     = "cloud-learning-platform"
  }
}

# ============================================================================
# 2. IAM GROUPS FOR ROLE-BASED ACCESS CONTROL
# ============================================================================

# Administrator Group
resource "aws_iam_group" "admin_group" {
  name = "cloud-learning-admins"
}

# Developer Group
resource "aws_iam_group" "developer_group" {
  name = "cloud-learning-developers"
}

# DevOps Group
resource "aws_iam_group" "devops_group" {
  name = "cloud-learning-devops-team"
}

# Operations Group
resource "aws_iam_group" "operations_group" {
  name = "cloud-learning-operations-team"
}

# ============================================================================
# 3. GROUP MEMBERSHIP
# ============================================================================

resource "aws_iam_user_group_membership" "admin_membership" {
  user   = aws_iam_user.admin_user.name
  groups = [aws_iam_group.admin_group.name]
}

resource "aws_iam_user_group_membership" "developer_membership" {
  user   = aws_iam_user.developer_user.name
  groups = [aws_iam_group.developer_group.name]
}

resource "aws_iam_user_group_membership" "devops_membership" {
  user   = aws_iam_user.devops_user.name
  groups = [aws_iam_group.devops_group.name]
}

resource "aws_iam_user_group_membership" "operations_membership" {
  user   = aws_iam_user.operations_user.name
  groups = [aws_iam_group.operations_group.name]
}

# ============================================================================
# 4. ADMINISTRATOR POLICY (Full Access)
# ============================================================================

resource "aws_iam_group_policy" "admin_policy" {
  name  = "admin-full-access"
  group = aws_iam_group.admin_group.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# 5. DEVELOPER POLICY (Limited but Functional Access)
# ============================================================================

resource "aws_iam_group_policy" "developer_policy" {
  name  = "developer-access"
  group = aws_iam_group.developer_group.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Access"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket",
          "s3:GetBucketVersioning"
        ]
        Resource = [
          "arn:aws:s3:::*"
        ]
      },
      {
        Sid      = "EC2Access"
        Effect   = "Allow"
        Action   = [
          "ec2:DescribeInstances",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSubnets",
          "ec2:DescribeVpcs",
          "ec2:GetConsoleOutput",
          "ec2:StartInstances",
          "ec2:StopInstances",
          "ec2:RebootInstances"
        ]
        Resource = "*"
      },
      {
        Sid      = "RDSAccess"
        Effect   = "Allow"
        Action   = [
          "rds:DescribeDBInstances",
          "rds:DescribeDBClusters",
          "rds-db:connect"
        ]
        Resource = "*"
      },
      {
        Sid      = "CloudWatchAccess"
        Effect   = "Allow"
        Action   = [
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:ListMetrics",
          "cloudwatch:GetDashboard",
          "logs:GetLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "*"
      },
      {
        Sid      = "LambdaReadAccess"
        Effect   = "Allow"
        Action   = [
          "lambda:ListFunctions",
          "lambda:GetFunction",
          "lambda:GetFunctionConfiguration",
          "logs:GetLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# 6. DEVOPS POLICY (Infrastructure Management)
# ============================================================================

resource "aws_iam_group_policy" "devops_policy" {
  name  = "devops-infrastructure-access"
  group = aws_iam_group.devops_group.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "TerraformStateAccess"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Query",
          "dynamodb:Scan"
        ]
        Resource = [
          "arn:aws:s3:::terraform-state-*",
          "arn:aws:dynamodb:*:*:table/terraform-locks"
        ]
      },
      {
        Sid      = "EC2FullAccess"
        Effect   = "Allow"
        Action   = [
          "ec2:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "RDSFullAccess"
        Effect   = "Allow"
        Action   = [
          "rds:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "S3FullAccess"
        Effect   = "Allow"
        Action   = [
          "s3:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "VPCAccess"
        Effect   = "Allow"
        Action   = [
          "ec2:*",
          "elasticloadbalancing:*",
          "autoscaling:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "CloudFormationAccess"
        Effect   = "Allow"
        Action   = [
          "cloudformation:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "IAMAccess"
        Effect   = "Allow"
        Action   = [
          "iam:Get*",
          "iam:List*",
          "iam:CreateRole",
          "iam:CreatePolicy",
          "iam:AttachRolePolicy",
          "iam:CreateInstanceProfile",
          "iam:AddRoleToInstanceProfile"
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# 7. OPERATIONS POLICY (Monitoring & Maintenance)
# ============================================================================

resource "aws_iam_group_policy" "operations_policy" {
  name  = "operations-monitoring-access"
  group = aws_iam_group.operations_group.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "CloudWatchFullAccess"
        Effect   = "Allow"
        Action   = [
          "cloudwatch:*",
          "logs:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "EC2Monitoring"
        Effect   = "Allow"
        Action   = [
          "ec2:DescribeInstances",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeNetworkInterfaces",
          "ec2:GetConsoleOutput"
        ]
        Resource = "*"
      },
      {
        Sid      = "RDSMonitoring"
        Effect   = "Allow"
        Action   = [
          "rds:DescribeDBInstances",
          "rds:DescribeDBClusters",
          "rds:DescribeEvents",
          "rds:ListTagsForResource"
        ]
        Resource = "*"
      },
      {
        Sid      = "SystemsManagerAccess"
        Effect   = "Allow"
        Action   = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath",
          "ssm:DescribeParameters"
        ]
        Resource = "arn:aws:ssm:*:*:parameter/cloud-learning/*"
      },
      {
        Sid      = "SNSAccess"
        Effect   = "Allow"
        Action   = [
          "sns:ListTopics",
          "sns:ListSubscriptions",
          "sns:GetTopicAttributes"
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# 8. SERVICE ACCOUNTS FOR MICROSERVICES
# ============================================================================

# Service Account for TTS Service
resource "aws_iam_user" "tts_service_account" {
  name = "tts-service-account"
  tags = {
    Environment = "production"
    Service     = "text-to-speech"
    Project     = "cloud-learning-platform"
  }
}

# Service Account for STT Service
resource "aws_iam_user" "stt_service_account" {
  name = "stt-service-account"
  tags = {
    Environment = "production"
    Service     = "speech-to-text"
    Project     = "cloud-learning-platform"
  }
}

# Service Account for Chat Service
resource "aws_iam_user" "chat_service_account" {
  name = "chat-service-account"
  tags = {
    Environment = "production"
    Service     = "chat"
    Project     = "cloud-learning-platform"
  }
}

# Service Account for Document Reader Service
resource "aws_iam_user" "document_reader_service_account" {
  name = "document-reader-service-account"
  tags = {
    Environment = "production"
    Service     = "document-reader"
    Project     = "cloud-learning-platform"
  }
}

# Service Account for Quiz Service
resource "aws_iam_user" "quiz_service_account" {
  name = "quiz-service-account"
  tags = {
    Environment = "production"
    Service     = "quiz"
    Project     = "cloud-learning-platform"
  }
}

# ============================================================================
# 9. SERVICE ACCOUNT POLICIES
# ============================================================================

# TTS Service Policy
resource "aws_iam_user_policy" "tts_service_policy" {
  name = "tts-service-policy"
  user = aws_iam_user.tts_service_account.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Access"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "arn:aws:s3:::cloud-learning-tts-*/*"
      },
      {
        Sid      = "KafkaPublish"
        Effect   = "Allow"
        Action   = [
          "kafka:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# STT Service Policy
resource "aws_iam_user_policy" "stt_service_policy" {
  name = "stt-service-policy"
  user = aws_iam_user.stt_service_account.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Access"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "arn:aws:s3:::cloud-learning-stt-*/*"
      },
      {
        Sid      = "RDSAccess"
        Effect   = "Allow"
        Action   = [
          "rds-db:connect"
        ]
        Resource = "*"
      },
      {
        Sid      = "KafkaPublish"
        Effect   = "Allow"
        Action   = [
          "kafka:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# Chat Service Policy
resource "aws_iam_user_policy" "chat_service_policy" {
  name = "chat-service-policy"
  user = aws_iam_user.chat_service_account.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Access"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "arn:aws:s3:::cloud-learning-chat-*/*"
      },
      {
        Sid      = "RDSAccess"
        Effect   = "Allow"
        Action   = [
          "rds-db:connect"
        ]
        Resource = "*"
      },
      {
        Sid      = "KafkaPublish"
        Effect   = "Allow"
        Action   = [
          "kafka:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# Document Reader Service Policy
resource "aws_iam_user_policy" "document_reader_service_policy" {
  name = "document-reader-service-policy"
  user = aws_iam_user.document_reader_service_account.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Access"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::cloud-learning-documents-*",
          "arn:aws:s3:::cloud-learning-documents-*/*"
        ]
      },
      {
        Sid      = "RDSAccess"
        Effect   = "Allow"
        Action   = [
          "rds-db:connect"
        ]
        Resource = "*"
      },
      {
        Sid      = "KafkaPublish"
        Effect   = "Allow"
        Action   = [
          "kafka:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# Quiz Service Policy
resource "aws_iam_user_policy" "quiz_service_policy" {
  name = "quiz-service-policy"
  user = aws_iam_user.quiz_service_account.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Access"
        Effect   = "Allow"
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "arn:aws:s3:::cloud-learning-quiz-*/*"
      },
      {
        Sid      = "RDSAccess"
        Effect   = "Allow"
        Action   = [
          "rds-db:connect"
        ]
        Resource = "*"
      },
      {
        Sid      = "KafkaPublish"
        Effect   = "Allow"
        Action   = [
          "kafka:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# 10. PASSWORD POLICY FOR MFA ENFORCEMENT
# ============================================================================

resource "aws_iam_account_password_policy" "strict" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_numbers               = true
  require_uppercase_characters  = true
  require_symbols               = true
  allow_users_to_change_password = true
  max_password_age              = 90
  password_reuse_prevention     = 24
  hard_expiry                   = false

  depends_on = [aws_iam_user.admin_user]
}

# ============================================================================
# 11. MFA DEVICE SETUP (Preparation for Virtual MFA)
# ============================================================================

# Virtual MFA device for admin user
resource "aws_iam_virtual_mfa_device" "admin_mfa" {
  virtual_mfa_device_name = "admin-mfa-device"
  depends_on = [aws_iam_user.admin_user]
}

# Note: Actual MFA activation requires manual CLI commands:
# aws iam enable-mfa-device --user-name cloud-learning-admin --serial-number arn:aws:iam::ACCOUNT_ID:mfa/admin-mfa-device --authentication-code1 CODE1 --authentication-code2 CODE2

# ============================================================================
# 12. ACCESS KEYS FOR SERVICE ACCOUNTS (For API Access)
# ============================================================================

# TTS Service Access Key
resource "aws_iam_access_key" "tts_service_key" {
  user = aws_iam_user.tts_service_account.name
}

# STT Service Access Key
resource "aws_iam_access_key" "stt_service_key" {
  user = aws_iam_user.stt_service_account.name
}

# Chat Service Access Key
resource "aws_iam_access_key" "chat_service_key" {
  user = aws_iam_user.chat_service_account.name
}

# Document Reader Service Access Key
resource "aws_iam_access_key" "document_reader_service_key" {
  user = aws_iam_user.document_reader_service_account.name
}

# Quiz Service Access Key
resource "aws_iam_access_key" "quiz_service_key" {
  user = aws_iam_user.quiz_service_account.name
}

# ============================================================================
# 13. OUTPUTS FOR SERVICE CREDENTIALS
# ============================================================================

output "tts_service_access_key_id" {
  value       = aws_iam_access_key.tts_service_key.id
  description = "TTS Service Access Key ID"
  sensitive   = false
}

output "tts_service_secret_access_key" {
  value       = aws_iam_access_key.tts_service_key.secret
  description = "TTS Service Secret Access Key"
  sensitive   = true
}

output "stt_service_access_key_id" {
  value       = aws_iam_access_key.stt_service_key.id
  description = "STT Service Access Key ID"
  sensitive   = false
}

output "stt_service_secret_access_key" {
  value       = aws_iam_access_key.stt_service_key.secret
  description = "STT Service Secret Access Key"
  sensitive   = true
}

output "chat_service_access_key_id" {
  value       = aws_iam_access_key.chat_service_key.id
  description = "Chat Service Access Key ID"
  sensitive   = false
}

output "chat_service_secret_access_key" {
  value       = aws_iam_access_key.chat_service_key.secret
  description = "Chat Service Secret Access Key"
  sensitive   = true
}

output "document_reader_service_access_key_id" {
  value       = aws_iam_access_key.document_reader_service_key.id
  description = "Document Reader Service Access Key ID"
  sensitive   = false
}

output "document_reader_service_secret_access_key" {
  value       = aws_iam_access_key.document_reader_service_key.secret
  description = "Document Reader Service Secret Access Key"
  sensitive   = true
}

output "quiz_service_access_key_id" {
  value       = aws_iam_access_key.quiz_service_key.id
  description = "Quiz Service Access Key ID"
  sensitive   = false
}

output "quiz_service_secret_access_key" {
  value       = aws_iam_access_key.quiz_service_key.secret
  description = "Quiz Service Secret Access Key"
  sensitive   = true
}

output "admin_user_arn" {
  value       = aws_iam_user.admin_user.arn
  description = "Admin User ARN"
}

output "developer_user_arn" {
  value       = aws_iam_user.developer_user.arn
  description = "Developer User ARN"
}

output "devops_user_arn" {
  value       = aws_iam_user.devops_user.arn
  description = "DevOps User ARN"
}

output "operations_user_arn" {
  value       = aws_iam_user.operations_user.arn
  description = "Operations User ARN"
}
