# Database Security Group
resource "aws_security_group" "rds_sg" {
  name   = "rds-sg"
  vpc_id = aws_vpc.main.id

  # Allow access from the App Server
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }
}

resource "aws_db_subnet_group" "main" {
  name       = "main-db-subnet-group"
  subnet_ids = aws_subnet.data[*].id
  tags       = { Name = "Main DB Subnet Group" }
}

# 1. User Management & Chat Service Database
# Combines: usermanagement (for user auth) and chatservice (for chat metadata)
resource "aws_db_instance" "user_and_chat_db" {
  identifier                = "user-and-chat-db"
  allocated_storage         = 25
  storage_type              = "gp3"
  engine                    = "postgres"
  engine_version            = "15"
  instance_class            = "db.t3.micro"
  db_name                   = "usermanagement"
  username                  = "dbadmin"
  password                  = random_password.user_and_chat_pass.result
  parameter_group_name      = "default.postgres15"
  skip_final_snapshot       = false
  final_snapshot_identifier = "user-and-chat-db-final-snapshot"
  multi_az                  = false
  publicly_accessible       = false

  backup_retention_period = 1
  backup_window           = "03:00-04:00"
  maintenance_window      = "mon:04:00-mon:05:00"
  storage_encrypted       = true

  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name

  tags = {
    Name        = "user-and-chat-db"
    Services    = "user-management and chat"
    Environment = var.environment
    Project     = "CloudLearningPlatform"
  }
}

# 2. Document Reader & Quiz Service Database
# Combines: documentreader (for document metadata) and quizservice (for quiz data)
resource "aws_db_instance" "documents_and_quiz_db" {
  identifier                = "documents-and-quiz-db"
  allocated_storage         = 25
  storage_type              = "gp3"
  engine                    = "postgres"
  engine_version            = "15"
  instance_class            = "db.t3.micro"
  db_name                   = "documentreader"
  username                  = "dbadmin"
  password                  = random_password.documents_and_quiz_pass.result
  parameter_group_name      = "default.postgres15"
  skip_final_snapshot       = false
  final_snapshot_identifier = "documents-and-quiz-db-final-snapshot"
  multi_az                  = false
  publicly_accessible       = false

  backup_retention_period = 1
  backup_window           = "03:00-04:00"
  maintenance_window      = "mon:04:00-mon:05:00"
  storage_encrypted       = true

  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name

  tags = {
    Name        = "documents-and-quiz-db"
    Services    = "document-reader and quiz"
    Environment = var.environment
    Project     = "CloudLearningPlatform"
  }
}

# Random Passwords for Each Database Instance (Secure Practice)
resource "random_password" "user_and_chat_pass" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "random_password" "documents_and_quiz_pass" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Database Endpoints Output
output "user_and_chat_db_endpoint" {
  description = "User Management & Chat Service Database endpoint"
  value       = aws_db_instance.user_and_chat_db.address
}

output "documents_and_quiz_db_endpoint" {
  description = "Document Reader & Quiz Service Database endpoint"
  value       = aws_db_instance.documents_and_quiz_db.address
}

# Secrets Output (For AWS Secrets Manager or documentation)
output "database_credentials" {
  description = "Database credentials (store in AWS Secrets Manager)"
  value = {
    user_and_chat = {
      endpoint = aws_db_instance.user_and_chat_db.address
      databases = {
        usermanagement = "User Management (stores user accounts, authentication)"
        chatservice    = "Chat Service (stores conversation metadata, preferences)"
      }
      username = "dbadmin"
      password = random_password.user_and_chat_pass.result
    }
    documents_and_quiz = {
      endpoint = aws_db_instance.documents_and_quiz_db.address
      databases = {
        documentreader = "Document Reader (stores document metadata, notes)"
        quizservice    = "Quiz Service (stores quiz definitions, user responses, scores)"
      }
      username = "dbadmin"
      password = random_password.documents_and_quiz_pass.result
    }
  }
  sensitive = true
}