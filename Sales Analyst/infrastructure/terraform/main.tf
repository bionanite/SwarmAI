# ============================================================================
# Sales Analytics Platform - Main Terraform Configuration
# Task 1.1.2: VPC & Network Configuration
# ============================================================================

terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Backend configuration for state management
  backend "s3" {
    # Configuration will be provided via backend config file
    # See: terraform/environments/prod/backend.conf
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "sales-analytics-platform"
      Environment = var.environment
      ManagedBy   = "terraform"
      Purpose     = "multi-tenant-saas"
    }
  }
}

# Data sources for availability zones
data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

# Generate random ID for unique resource naming
resource "random_id" "vpc_suffix" {
  byte_length = 4
}

# Local values for configuration
locals {
  # Use first 3 available AZs for high availability
  azs = slice(data.aws_availability_zones.available.names, 0, 3)

  # Common tags for all resources
  common_tags = {
    Project     = "sales-analytics-platform"
    Environment = var.environment
    ManagedBy   = "terraform"
    Purpose     = "multi-tenant-saas"
  }

  # VPC naming convention
  vpc_name = "${var.project_name}-${var.environment}-vpc-${random_id.vpc_suffix.hex}"
}