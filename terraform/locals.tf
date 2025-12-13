# Local values for common configuration

locals {
  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region

  # Common tags for all resources
  common_tags = {
    Project     = local.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
    CreatedAt   = "2025-12-13"
  }

  # Note: kafka_brokers_string and kafka_topics are defined in kafka_config.tf
}

