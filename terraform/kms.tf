# ============================================================================
# KMS ENCRYPTION KEYS - PHASE 3 REQUIREMENT
# Purpose: Service-specific encryption keys for S3 buckets and databases
# Each microservice has its own KMS key for data isolation
# ============================================================================

# Data source for current AWS account
data "aws_caller_identity" "current" {}

# ============================================================================
# DOCUMENT READER SERVICE KMS KEY
# ============================================================================

resource "aws_kms_key" "document_reader_s3" {
  description             = "KMS key for Document Reader S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "document-reader-s3-key"
    Service = "document-reader"
    Type    = "S3"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "document_reader_s3" {
  name          = "alias/document-reader-s3"
  target_key_id = aws_kms_key.document_reader_s3.key_id
}

resource "aws_kms_key" "document_reader_rds" {
  description             = "KMS key for Document Reader RDS encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "document-reader-rds-key"
    Service = "document-reader"
    Type    = "RDS"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "document_reader_rds" {
  name          = "alias/document-reader-rds"
  target_key_id = aws_kms_key.document_reader_rds.key_id
}

# ============================================================================
# QUIZ SERVICE KMS KEY
# ============================================================================

resource "aws_kms_key" "quiz_s3" {
  description             = "KMS key for Quiz Service S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "quiz-s3-key"
    Service = "quiz"
    Type    = "S3"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "quiz_s3" {
  name          = "alias/quiz-s3"
  target_key_id = aws_kms_key.quiz_s3.key_id
}

resource "aws_kms_key" "quiz_rds" {
  description             = "KMS key for Quiz Service RDS encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "quiz-rds-key"
    Service = "quiz"
    Type    = "RDS"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "quiz_rds" {
  name          = "alias/quiz-rds"
  target_key_id = aws_kms_key.quiz_rds.key_id
}

# ============================================================================
# CHAT SERVICE KMS KEY
# ============================================================================

resource "aws_kms_key" "chat_s3" {
  description             = "KMS key for Chat Service S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "chat-s3-key"
    Service = "chat"
    Type    = "S3"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "chat_s3" {
  name          = "alias/chat-s3"
  target_key_id = aws_kms_key.chat_s3.key_id
}

resource "aws_kms_key" "chat_rds" {
  description             = "KMS key for Chat Service RDS encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "chat-rds-key"
    Service = "chat"
    Type    = "RDS"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "chat_rds" {
  name          = "alias/chat-rds"
  target_key_id = aws_kms_key.chat_rds.key_id
}

# ============================================================================
# STT (SPEECH-TO-TEXT) SERVICE KMS KEY
# ============================================================================

resource "aws_kms_key" "stt_s3" {
  description             = "KMS key for STT Service S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "stt-s3-key"
    Service = "stt"
    Type    = "S3"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "stt_s3" {
  name          = "alias/stt-s3"
  target_key_id = aws_kms_key.stt_s3.key_id
}

resource "aws_kms_key" "stt_rds" {
  description             = "KMS key for STT Service RDS encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "stt-rds-key"
    Service = "stt"
    Type    = "RDS"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "stt_rds" {
  name          = "alias/stt-rds"
  target_key_id = aws_kms_key.stt_rds.key_id
}

# ============================================================================
# TTS (TEXT-TO-SPEECH) SERVICE KMS KEY
# ============================================================================

resource "aws_kms_key" "tts_s3" {
  description             = "KMS key for TTS Service S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "tts-s3-key"
    Service = "tts"
    Type    = "S3"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "tts_s3" {
  name          = "alias/tts-s3"
  target_key_id = aws_kms_key.tts_s3.key_id
}

resource "aws_kms_key" "tts_rds" {
  description             = "KMS key for TTS Service RDS encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "tts-rds-key"
    Service = "tts"
    Type    = "RDS"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "tts_rds" {
  name          = "alias/tts-rds"
  target_key_id = aws_kms_key.tts_rds.key_id
}

# ============================================================================
# SHARED ASSETS KMS KEY (for shared-assets bucket)
# ============================================================================

resource "aws_kms_key" "shared_assets" {
  description             = "KMS key for Shared Assets S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = {
    Name    = "shared-assets-s3-key"
    Service = "shared"
    Type    = "S3"
    Phase   = "3"
  }
}

resource "aws_kms_alias" "shared_assets" {
  name          = "alias/shared-assets-s3"
  target_key_id = aws_kms_key.shared_assets.key_id
}

# ============================================================================
# OUTPUTS
# ============================================================================

output "kms_key_ids" {
  description = "Map of service names to their KMS key IDs"
  value = {
    document_reader_s3  = aws_kms_key.document_reader_s3.id
    document_reader_rds = aws_kms_key.document_reader_rds.id
    quiz_s3             = aws_kms_key.quiz_s3.id
    quiz_rds            = aws_kms_key.quiz_rds.id
    chat_s3             = aws_kms_key.chat_s3.id
    chat_rds            = aws_kms_key.chat_rds.id
    stt_s3              = aws_kms_key.stt_s3.id
    stt_rds             = aws_kms_key.stt_rds.id
    tts_s3              = aws_kms_key.tts_s3.id
    tts_rds             = aws_kms_key.tts_rds.id
    shared_assets       = aws_kms_key.shared_assets.id
  }
}

output "kms_key_arns" {
  description = "Map of service names to their KMS key ARNs"
  value = {
    document_reader_s3  = aws_kms_key.document_reader_s3.arn
    document_reader_rds = aws_kms_key.document_reader_rds.arn
    quiz_s3             = aws_kms_key.quiz_s3.arn
    quiz_rds            = aws_kms_key.quiz_rds.arn
    chat_s3             = aws_kms_key.chat_s3.arn
    chat_rds            = aws_kms_key.chat_rds.arn
    stt_s3              = aws_kms_key.stt_s3.arn
    stt_rds             = aws_kms_key.stt_rds.arn
    tts_s3              = aws_kms_key.tts_s3.arn
    tts_rds             = aws_kms_key.tts_rds.arn
    shared_assets       = aws_kms_key.shared_assets.arn
  }
}
