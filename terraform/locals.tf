# ============================================================================
# COMMON LOCALS - Shared values across all Terraform files
# ============================================================================

locals {
  # Project identification
  project_name = var.project_name
  environment  = var.environment
  
  # Common tags for all resources
  common_tags = {
    Project     = "CloudLearningPlatform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# Data source for current AWS account
data "aws_caller_identity" "current" {}

# Data source for Amazon Linux 2 AMI (used by kafka.tf)
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]
  
  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
  
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
