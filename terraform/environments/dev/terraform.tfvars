# Development Environment Configuration
# Location: Cloud-Computing-Project/terraform/environments/dev

terraform {
  backend "s3" {
    bucket         = "cloud-learning-tf-state-526275945875"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}

variable "environment" {
  default = "dev"
}

variable "instance_type" {
  default = "t3.medium"
}

variable "min_size" {
  default = 1
}

variable "max_size" {
  default = 3
}

variable "desired_capacity" {
  default = 2
}

variable "enable_detailed_monitoring" {
  default = true
}

variable "log_retention_days" {
  default = 7
}

variable "backup_retention_period" {
  default = 1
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

# Alerting thresholds
variable "cpu_threshold_high" {
  default = 70
}

variable "cpu_threshold_low" {
  default = 30
}

variable "unhealthy_host_count_threshold" {
  default = 1
}
