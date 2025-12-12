provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Project     = "CloudLearningPlatform"
      Environment = var.environment
    }
  }
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}