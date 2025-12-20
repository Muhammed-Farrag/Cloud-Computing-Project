# ============================================================================
# ECR LIFECYCLE POLICIES - PHASE 3 REQUIREMENT
# Purpose: Automatic cleanup of old/untagged container images
# Reduces storage costs and improves repository management
# ============================================================================

# ============================================================================
# ECR REPOSITORIES CREATION (if not already exists)
# ============================================================================

# Note: ECR repositories should already exist from Phase 2
# These lifecycle policies are applied to existing repositories

# ============================================================================
# DOCUMENT READER ECR LIFECYCLE POLICY
# ============================================================================

resource "aws_ecr_lifecycle_policy" "document_reader" {
  repository = "cloud-learning-document-reader"
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 5 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "release", "prod"]
          countType     = "imageCountMoreThan"
          countNumber   = 5
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Delete untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 3
        description  = "Delete all other images after 30 days"
        selection = {
          tagStatus   = "any"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 30
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# ============================================================================
# QUIZ SERVICE ECR LIFECYCLE POLICY
# ============================================================================

resource "aws_ecr_lifecycle_policy" "quiz" {
  repository = "cloud-learning-quiz-service"
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 5 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "release", "prod"]
          countType     = "imageCountMoreThan"
          countNumber   = 5
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Delete untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 3
        description  = "Delete all other images after 30 days"
        selection = {
          tagStatus   = "any"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 30
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# ============================================================================
# CHAT SERVICE ECR LIFECYCLE POLICY
# ============================================================================

resource "aws_ecr_lifecycle_policy" "chat" {
  repository = "cloud-learning-chat-service"
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 5 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "release", "prod"]
          countType     = "imageCountMoreThan"
          countNumber   = 5
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Delete untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 3
        description  = "Delete all other images after 30 days"
        selection = {
          tagStatus   = "any"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 30
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# ============================================================================
# STT SERVICE ECR LIFECYCLE POLICY
# ============================================================================

resource "aws_ecr_lifecycle_policy" "stt" {
  repository = "cloud-learning-stt-service"
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 5 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "release", "prod"]
          countType     = "imageCountMoreThan"
          countNumber   = 5
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Delete untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 3
        description  = "Delete all other images after 30 days"
        selection = {
          tagStatus   = "any"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 30
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# ============================================================================
# TTS SERVICE ECR LIFECYCLE POLICY
# ============================================================================

resource "aws_ecr_lifecycle_policy" "tts" {
  repository = "cloud-learning-tts-service"
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 5 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "release", "prod"]
          countType     = "imageCountMoreThan"
          countNumber   = 5
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Delete untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 3
        description  = "Delete all other images after 30 days"
        selection = {
          tagStatus   = "any"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 30
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# ============================================================================
# OUTPUTS
# ============================================================================

output "document_reader_lifecycle_policy_arn" {
  description = "ARN of Document Reader ECR lifecycle policy"
  value       = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/document-reader-service"
}

output "quiz_lifecycle_policy_arn" {
  description = "ARN of Quiz ECR lifecycle policy"
  value       = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/quiz-service"
}

output "chat_lifecycle_policy_arn" {
  description = "ARN of Chat ECR lifecycle policy"
  value       = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/chat-service"
}

output "stt_lifecycle_policy_arn" {
  description = "ARN of STT ECR lifecycle policy"
  value       = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/stt-service"
}

output "tts_lifecycle_policy_arn" {
  description = "ARN of TTS ECR lifecycle policy"
  value       = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/tts-service"
}
