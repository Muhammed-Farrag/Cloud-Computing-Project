# Staging Environment Configuration
# Location: Cloud-Computing-Project/terraform/environments/staging

terraform {
  backend "s3" {
    bucket         = "cloud-learning-tf-state-526275945875"
    key            = "staging/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}

variable "environment" {
  default = "staging"
}

variable "instance_type" {
  default = "t3.large"
}

variable "min_size" {
  default = 2
}

variable "max_size" {
  default = 5
}

variable "desired_capacity" {
  default = 3
}

variable "enable_detailed_monitoring" {
  default = true
}

variable "log_retention_days" {
  default = 30
}

variable "backup_retention_period" {
  default = 7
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

# Alerting thresholds (more strict than dev)
variable "cpu_threshold_high" {
  default = 60
}

variable "cpu_threshold_low" {
  default = 25
}

variable "unhealthy_host_count_threshold" {
  default = 1
}
