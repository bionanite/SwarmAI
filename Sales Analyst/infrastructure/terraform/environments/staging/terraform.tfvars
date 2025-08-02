# ============================================================================
# Sales Analytics Platform - Staging Environment Configuration
# Task 1.1.4: CI/CD Pipeline Setup - Environment Variables
# ============================================================================

# Environment Configuration
environment     = "staging"
project_name    = "sales-analytics"
aws_region      = "us-west-2"

# VPC Configuration
vpc_cidr                = "10.10.0.0/16"
enable_dns_hostnames    = true
enable_dns_support      = true
enable_nat_gateway      = true
single_nat_gateway      = false  # Multi-AZ for staging
enable_vpn_gateway      = false

# Public Subnet Configuration
public_subnet_cidrs = [
  "10.10.1.0/24",  # us-west-2a
  "10.10.2.0/24",  # us-west-2b
  "10.10.3.0/24"   # us-west-2c
]

# Private Subnet Configuration
private_subnet_cidrs = [
  "10.10.11.0/24", # us-west-2a
  "10.10.12.0/24", # us-west-2b
  "10.10.13.0/24"  # us-west-2c
]

# Database Subnet Configuration
database_subnet_cidrs = [
  "10.10.21.0/24", # us-west-2a
  "10.10.22.0/24", # us-west-2b
  "10.10.23.0/24"  # us-west-2c
]

# EKS Configuration
eks_cluster_version         = "1.28"
eks_node_instance_types     = ["t3.large", "t3.xlarge"]
eks_node_capacity_type      = "ON_DEMAND"
eks_node_desired_size       = 3
eks_node_max_size          = 10
eks_node_min_size          = 2
enable_eks_cluster_logging  = true
eks_log_types              = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
enable_eks_addons          = true

# Security Configuration
allowed_cidr_blocks     = ["10.0.0.0/8", "172.16.0.0/12"]  # Private networks only
enable_security_groups  = true

# Multi-tenant Configuration
max_tenants = 200  # Moderate limit for staging

# Monitoring and Logging
enable_cloudtrail           = true
enable_config              = true
enable_cost_optimization   = true

# Staging-specific Settings
enable_deletion_protection  = true   # Protection enabled for staging
backup_retention_days      = 14      # Medium retention for staging
enable_point_in_time_recovery = true # Enabled for testing recovery procedures

# Performance Settings
enable_performance_insights = true
monitoring_interval        = 60

# RDS Configuration
rds_engine_version              = "15.4"
rds_instance_class             = "db.t3.small"   # Larger for staging
rds_allocated_storage          = 50              # More storage for staging
rds_max_allocated_storage      = 500
rds_database_name              = "salesanalytics_staging"
rds_master_username            = "salesadmin"
rds_master_password            = "StagingPassword123!" # Use Secrets Manager in production
rds_multi_az                   = true            # Multi-AZ for high availability
rds_backup_retention_period    = 7              # Medium retention for staging
rds_backup_window              = "03:00-04:00"
rds_maintenance_window         = "sun:04:00-sun:05:00"
rds_deletion_protection        = true           # Protection enabled
rds_auto_minor_version_upgrade = true
rds_max_connections            = 200            # More connections for staging
rds_monitoring_interval        = 60             # Enhanced monitoring enabled
enable_performance_insights    = true           # Performance insights enabled
performance_insights_retention = 7
cloudwatch_logs_retention_days = 14             # Medium retention

# Read Replica Configuration (enabled for staging)
create_read_replica            = true           # Test analytics workload
read_replica_instance_class    = "db.t3.small"
replica_max_connections        = 300

# Database Security
database_admin_cidr_blocks     = ["10.0.0.0/8"] # Private networks only
sns_topic_arn                  = ""             # Configure SNS topic ARN

# Tags
additional_tags = {
  Environment     = "staging"
  CostCenter     = "engineering"
  Owner          = "platform-team"
  Purpose        = "pre-production-testing"
  AutoShutdown   = "false"
  BackupRequired = "true"
  Compliance     = "required"
  DatabaseTier   = "staging"
}