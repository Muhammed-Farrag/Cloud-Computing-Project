# Production Environment Configuration
# Location: Cloud-Computing-Project/terraform/environments/prod

terraform {
  backend "s3" {
    bucket         = "cloud-learning-tf-state-526275945875"
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}

variable "environment" {
  default = "prod"
}

variable "instance_type" {
  default = "t3.xlarge"
}

variable "min_size" {
  default = 3
}

variable "max_size" {
  default = 10
}

variable "desired_capacity" {
  default = 5
}

variable "enable_detailed_monitoring" {
  default = true
}

variable "log_retention_days" {
  default = 90
}

variable "backup_retention_period" {
  default = 30
}

# Database encryption
variable "enable_database_encryption" {
  default = true
}

# WAF and Security
variable "enable_waf" {
  default = true
}

variable "enable_cloudtrail" {
  default = true
}

# Alerting thresholds (most strict for production)
variable "cpu_threshold_high" {
  default = 50
}

variable "cpu_threshold_low" {
  default = 20
}

variable "unhealthy_host_count_threshold" {
  default = 0
}
