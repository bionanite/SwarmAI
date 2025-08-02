# ============================================================================
# Sales Analytics Platform - Production Environment Configuration
# Task 1.1.4: CI/CD Pipeline Setup - Environment Variables
# ============================================================================

# Environment Configuration
environment     = "prod"
project_name    = "sales-analytics"
aws_region      = "us-west-2"

# VPC Configuration
vpc_cidr                = "10.20.0.0/16"
enable_dns_hostnames    = true
enable_dns_support      = true
enable_nat_gateway      = true
single_nat_gateway      = false  # Multi-AZ NAT for high availability
enable_vpn_gateway      = true   # VPN for secure admin access

# Public Subnet Configuration
public_subnet_cidrs = [
  "10.20.1.0/24",  # us-west-2a
  "10.20.2.0/24",  # us-west-2b
  "10.20.3.0/24"   # us-west-2c
]

# Private Subnet Configuration
private_subnet_cidrs = [
  "10.20.11.0/24", # us-west-2a
  "10.20.12.0/24", # us-west-2b
  "10.20.13.0/24"  # us-west-2c
]

# Database Subnet Configuration
database_subnet_cidrs = [
  "10.20.21.0/24", # us-west-2a
  "10.20.22.0/24", # us-west-2b
  "10.20.23.0/24"  # us-west-2c
]

# EKS Configuration
eks_cluster_version         = "1.28"
eks_node_instance_types     = ["m5.large", "m5.xlarge", "m5.2xlarge"]
eks_node_capacity_type      = "ON_DEMAND"  # On-demand for production stability
eks_node_desired_size       = 6
eks_node_max_size          = 20
eks_node_min_size          = 3
enable_eks_cluster_logging  = true
eks_log_types              = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
enable_eks_addons          = true

# Security Configuration
allowed_cidr_blocks     = [
  "10.20.0.0/16",    # VPC CIDR
  "203.0.113.0/24"   # Office IP range (example)
]
enable_security_groups  = true

# Multi-tenant Configuration
max_tenants = 1000  # Full production capacity

# Monitoring and Logging
enable_cloudtrail           = true
enable_config              = true
enable_cost_optimization   = false  # Prioritize performance over cost in production

# Production-specific Settings
enable_deletion_protection    = true   # Full protection for production
backup_retention_days        = 30      # Extended retention for production
enable_point_in_time_recovery = true   # Full PITR for production
enable_cross_region_backup   = true    # Cross-region backup for DR

# High Availability Settings
multi_az_deployment         = true
enable_read_replicas       = true
read_replica_count         = 2

# Performance Settings
enable_performance_insights = true
monitoring_interval        = 15  # More frequent monitoring for production
enable_enhanced_monitoring = true

# Security Settings
enable_encryption_at_rest   = true
enable_encryption_in_transit = true
enable_backup_encryption    = true
kms_key_rotation_enabled   = true

# Compliance Settings
enable_compliance_monitoring = true
enable_access_logging       = true
enable_resource_tagging     = true

# RDS Configuration
rds_engine_version              = "15.4"
rds_instance_class             = "db.r6g.large"  # Production-grade instance
rds_allocated_storage          = 100             # Production storage
rds_max_allocated_storage      = 1000            # Auto-scaling up to 1TB
rds_database_name              = "salesanalytics"
rds_master_username            = "salesadmin"
rds_master_password            = "ProdPassword123!ChangeMe" # Use Secrets Manager rotation
rds_multi_az                   = true            # Full Multi-AZ for HA
rds_backup_retention_period    = 30             # Extended retention for production
rds_backup_window              = "03:00-04:00"
rds_maintenance_window         = "sun:04:00-sun:05:00"
rds_deletion_protection        = true           # Full protection
rds_auto_minor_version_upgrade = false          # Manual control in production
rds_max_connections            = 500            # High connection limit
rds_monitoring_interval        = 15             # Detailed monitoring
enable_performance_insights    = true           # Full performance insights
performance_insights_retention = 731            # 2-year retention for production
cloudwatch_logs_retention_days = 90             # Extended log retention

# Read Replica Configuration (enabled for production analytics)
create_read_replica            = true           # Analytics workload separation
read_replica_instance_class    = "db.r6g.xlarge" # Larger replica for analytics
replica_max_connections        = 1000

# Database Security
database_admin_cidr_blocks     = [
  "10.20.0.0/16",              # Production VPC
  "203.0.113.0/24"             # Office IP range (example)
]
sns_topic_arn                  = "arn:aws:sns:us-west-2:123456789012:production-alerts" # Configure actual SNS topic

# Tags
additional_tags = {
  Environment      = "production"
  CostCenter      = "operations"
  Owner           = "platform-team"
  Purpose         = "production-workload"
  AutoShutdown    = "false"
  BackupRequired  = "true"
  Compliance      = "required"
  DataClass       = "confidential"
  BusinessUnit    = "sales-analytics"
  SLA             = "99.9-percent"
  DisasterRecovery = "required"
  DatabaseTier    = "production"
}