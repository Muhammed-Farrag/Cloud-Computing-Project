# ============================================================================
# AWS SECRETS MANAGER CONFIGURATION - PHASE 3 REQUIREMENT
# Purpose: Secure storage of database credentials for all microservices
# Each service has unique credentials stored in Secrets Manager
# Automatic rotation can be enabled for enhanced security
# ============================================================================

# ============================================================================
# DOCUMENT READER SERVICE SECRETS
# ============================================================================

resource "random_password" "document_reader_db_password" {
  length  = 32
  special = true
  # Exclude characters that might cause issues in connection strings
  override_special = "!#$%&*-_=+:<>?"
}

resource "aws_secretsmanager_secret" "document_reader_db" {
  name                    = "/${var.environment}/document-reader/db-credentials"
  description             = "Database credentials for Document Reader microservice"
  recovery_window_in_days = 7
  kms_key_id              = aws_kms_key.shared_assets.id  # Use shared key for secrets encryption

  tags = {
    Service     = "document-reader"
    Environment = var.environment
    Phase       = "3"
  }
}

resource "aws_secretsmanager_secret_version" "document_reader_db" {
  secret_id = aws_secretsmanager_secret.document_reader_db.id
  secret_string = jsonencode({
    username = "document_reader_user"
    password = random_password.document_reader_db_password.result
    engine   = "postgres"
    host     = aws_db_instance.documents_and_quiz_db.address
    port     = 5432
    dbname   = "document_reader_db"
    url      = "postgresql://document_reader_user:${random_password.document_reader_db_password.result}@${aws_db_instance.documents_and_quiz_db.address}:5432/document_reader_db"
  })
}

# ============================================================================
# QUIZ SERVICE SECRETS
# ============================================================================

resource "random_password" "quiz_db_password" {
  length  = 32
  special = true
  override_special = "!#$%&*-_=+:<>?"
}

resource "aws_secretsmanager_secret" "quiz_db" {
  name                    = "/${var.environment}/quiz/db-credentials"
  description             = "Database credentials for Quiz microservice"
  recovery_window_in_days = 7
  kms_key_id              = aws_kms_key.shared_assets.id

  tags = {
    Service     = "quiz"
    Environment = var.environment
    Phase       = "3"
  }
}

resource "aws_secretsmanager_secret_version" "quiz_db" {
  secret_id = aws_secretsmanager_secret.quiz_db.id
  secret_string = jsonencode({
    username = "quiz_user"
    password = random_password.quiz_db_password.result
    engine   = "postgres"
    host     = aws_db_instance.documents_and_quiz_db.address
    port     = 5432
    dbname   = "quiz_db"
    url      = "postgresql://quiz_user:${random_password.quiz_db_password.result}@${aws_db_instance.documents_and_quiz_db.address}:5432/quiz_db"
  })
}

# ============================================================================
# CHAT SERVICE SECRETS
# ============================================================================

resource "random_password" "chat_db_password" {
  length  = 32
  special = true
  override_special = "!#$%&*-_=+:<>?"
}

resource "aws_secretsmanager_secret" "chat_db" {
  name                    = "/${var.environment}/chat/db-credentials"
  description             = "Database credentials for Chat microservice"
  recovery_window_in_days = 7
  kms_key_id              = aws_kms_key.shared_assets.id

  tags = {
    Service     = "chat"
    Environment = var.environment
    Phase       = "3"
  }
}

resource "aws_secretsmanager_secret_version" "chat_db" {
  secret_id = aws_secretsmanager_secret.chat_db.id
  secret_string = jsonencode({
    username = "chat_user"
    password = random_password.chat_db_password.result
    engine   = "postgres"
    host     = aws_db_instance.user_and_chat_db.address
    port     = 5432
    dbname   = "chat_db"
    url      = "postgresql://chat_user:${random_password.chat_db_password.result}@${aws_db_instance.user_and_chat_db.address}:5432/chat_db"
  })
}

# ============================================================================
# STT (SPEECH-TO-TEXT) SERVICE SECRETS
# ============================================================================

resource "random_password" "stt_db_password" {
  length  = 32
  special = true
  override_special = "!#$%&*-_=+:<>?"
}

resource "aws_secretsmanager_secret" "stt_db" {
  name                    = "/${var.environment}/stt/db-credentials"
  description             = "Database credentials for STT microservice"
  recovery_window_in_days = 7
  kms_key_id              = aws_kms_key.shared_assets.id

  tags = {
    Service     = "stt"
    Environment = var.environment
    Phase       = "3"
  }
}

resource "aws_secretsmanager_secret_version" "stt_db" {
  secret_id = aws_secretsmanager_secret.stt_db.id
  secret_string = jsonencode({
    username = "stt_user"
    password = random_password.stt_db_password.result
    engine   = "postgres"
    host     = aws_db_instance.user_and_chat_db.address
    port     = 5432
    dbname   = "stt_db"
    url      = "postgresql://stt_user:${random_password.stt_db_password.result}@${aws_db_instance.user_and_chat_db.address}:5432/stt_db"
  })
}

# ============================================================================
# TTS (TEXT-TO-SPEECH) SERVICE SECRETS
# ============================================================================

resource "random_password" "tts_db_password" {
  length  = 32
  special = true
  override_special = "!#$%&*-_=+:<>?"
}

resource "aws_secretsmanager_secret" "tts_db" {
  name                    = "/${var.environment}/tts/db-credentials"
  description             = "Database credentials for TTS microservice"
  recovery_window_in_days = 7
  kms_key_id              = aws_kms_key.shared_assets.id

  tags = {
    Service     = "tts"
    Environment = var.environment
    Phase       = "3"
  }
}

resource "aws_secretsmanager_secret_version" "tts_db" {
  secret_id = aws_secretsmanager_secret.tts_db.id
  secret_string = jsonencode({
    username = "tts_user"
    password = random_password.tts_db_password.result
    engine   = "postgres"
    host     = aws_db_instance.user_and_chat_db.address
    port     = 5432
    dbname   = "tts_db"
    url      = "postgresql://tts_user:${random_password.tts_db_password.result}@${aws_db_instance.user_and_chat_db.address}:5432/tts_db"
  })
}

# ============================================================================
# IAM POLICY FOR SERVICES TO READ SECRETS
# ============================================================================

# Policy allowing EC2 instances to read their own service secrets
resource "aws_iam_policy" "read_secrets" {
  name        = "read-service-secrets"
  description = "Allow services to read their own database credentials from Secrets Manager"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadOwnServiceSecret"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          aws_secretsmanager_secret.document_reader_db.arn,
          aws_secretsmanager_secret.quiz_db.arn,
          aws_secretsmanager_secret.chat_db.arn,
          aws_secretsmanager_secret.stt_db.arn,
          aws_secretsmanager_secret.tts_db.arn
        ]
      },
      {
        Sid    = "DecryptSecrets"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = aws_kms_key.shared_assets.arn
      }
    ]
  })
}

# Attach policy to EC2 role
resource "aws_iam_role_policy_attachment" "ec2_read_secrets" {
  role       = aws_iam_role.ec2_app_role.name
  policy_arn = aws_iam_policy.read_secrets.arn
}

# ============================================================================
# OUTPUTS
# ============================================================================

output "secrets_manager_arns" {
  description = "ARNs of Secrets Manager secrets for each service"
  value = {
    document_reader = aws_secretsmanager_secret.document_reader_db.arn
    quiz            = aws_secretsmanager_secret.quiz_db.arn
    chat            = aws_secretsmanager_secret.chat_db.arn
    stt             = aws_secretsmanager_secret.stt_db.arn
    tts             = aws_secretsmanager_secret.tts_db.arn
  }
}

output "secrets_manager_names" {
  description = "Secret names in Secrets Manager for easy retrieval"
  value = {
    document_reader = aws_secretsmanager_secret.document_reader_db.name
    quiz            = aws_secretsmanager_secret.quiz_db.name
    chat            = aws_secretsmanager_secret.chat_db.name
    stt             = aws_secretsmanager_secret.stt_db.name
    tts             = aws_secretsmanager_secret.tts_db.name
  }
}
