# ============================================================================
# Sales Analytics Platform - Development Environment Configuration
# Task 1.1.4: CI/CD Pipeline Setup - Environment Variables
# ============================================================================

# Environment Configuration
environment     = "dev"
project_name    = "sales-analytics"
aws_region      = "us-west-2"

# VPC Configuration
vpc_cidr                = "10.0.0.0/16"
enable_dns_hostnames    = true
enable_dns_support      = true
enable_nat_gateway      = true
single_nat_gateway      = true  # Cost optimization for dev
enable_vpn_gateway      = false

# Public Subnet Configuration
public_subnet_cidrs = [
  "10.0.1.0/24",  # us-west-2a
  "10.0.2.0/24",  # us-west-2b
  "10.0.3.0/24"   # us-west-2c
]

# Private Subnet Configuration
private_subnet_cidrs = [
  "10.0.11.0/24", # us-west-2a
  "10.0.12.0/24", # us-west-2b
  "10.0.13.0/24"  # us-west-2c
]

# Database Subnet Configuration
database_subnet_cidrs = [
  "10.0.21.0/24", # us-west-2a
  "10.0.22.0/24", # us-west-2b
  "10.0.23.0/24"  # us-west-2c
]

# EKS Configuration
eks_cluster_version         = "1.28"
eks_node_instance_types     = ["t3.medium", "t3.large"]
eks_node_capacity_type      = "ON_DEMAND"
eks_node_desired_size       = 2
eks_node_max_size          = 5
eks_node_min_size          = 1
enable_eks_cluster_logging  = true
eks_log_types              = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
enable_eks_addons          = true

# Security Configuration
allowed_cidr_blocks     = []  # Empty for development (open access)
enable_security_groups  = true

# Multi-tenant Configuration
max_tenants = 50  # Limited for development

# Monitoring and Logging
enable_cloudtrail           = true
enable_config              = false  # Disabled for cost optimization in dev
enable_cost_optimization   = true

# Development-specific Settings
enable_deletion_protection  = false  # Allow easy cleanup in dev
backup_retention_days      = 7       # Shorter retention for dev
enable_point_in_time_recovery = false # Disabled for cost optimization

# RDS Configuration
rds_engine_version              = "15.4"
rds_instance_class             = "db.t3.micro"
rds_allocated_storage          = 20
rds_max_allocated_storage      = 100
rds_database_name              = "salesanalytics_dev"
rds_master_username            = "salesadmin"
rds_master_password            = "DevPassword123!" # Change in production
rds_multi_az                   = false  # Single AZ for cost optimization
rds_backup_retention_period    = 3      # Shorter retention for dev
rds_backup_window              = "03:00-04:00"
rds_maintenance_window         = "sun:04:00-sun:05:00"
rds_deletion_protection        = false  # Allow deletion in dev
rds_auto_minor_version_upgrade = true
rds_max_connections            = 100
rds_monitoring_interval        = 0      # No enhanced monitoring in dev
enable_performance_insights    = false  # Disabled for cost optimization
performance_insights_retention = 7
cloudwatch_logs_retention_days = 3      # Shorter retention for dev

# Read Replica Configuration (disabled for dev)
create_read_replica            = false
read_replica_instance_class    = "db.t3.micro"
replica_max_connections        = 200

# Database Security
database_admin_cidr_blocks     = []     # Open for development
sns_topic_arn                  = ""     # No alerting in dev

# Tags
additional_tags = {
  Environment     = "development"
  CostCenter     = "engineering"
  Owner          = "platform-team"
  Purpose        = "development-testing"
  AutoShutdown   = "true"
  BackupRequired = "false"
  DatabaseTier   = "development"
}