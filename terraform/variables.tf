variable "aws_region" {
  description = "AWS Region"
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment Environment (e.g., dev, prod)"
  default     = "dev"
}

variable "project_name" {
  default = "cloud-learning"
}

# PDF Requirement[cite: 65]: VPC CIDR
variable "vpc_cidr" {
  default = "10.0.0.0/16"
}
variable "key_name" {
  description = "Name of the SSH key pair in AWS"
  type        = string
}