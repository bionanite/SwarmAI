# ============================================================================
# Sales Analytics Platform - Terraform Outputs
# Task 1.1.2: VPC & Network Configuration - Infrastructure Outputs
# ============================================================================

# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_arn" {
  description = "ARN of the VPC"
  value       = aws_vpc.main.arn
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "vpc_name" {
  description = "Name of the VPC"
  value       = local.vpc_name
}

# Internet Gateway
output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

# Subnet Outputs
output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "IDs of the database subnets"
  value       = aws_subnet.database[*].id
}

output "public_subnet_cidrs" {
  description = "CIDR blocks of the public subnets"
  value       = aws_subnet.public[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "CIDR blocks of the private subnets"
  value       = aws_subnet.private[*].cidr_block
}

output "database_subnet_cidrs" {
  description = "CIDR blocks of the database subnets"
  value       = aws_subnet.database[*].cidr_block
}

# Availability Zones
output "availability_zones" {
  description = "List of availability zones used"
  value       = local.azs
}

# Database Subnet Group
output "database_subnet_group_name" {
  description = "Name of the database subnet group"
  value       = aws_db_subnet_group.main.name
}

output "database_subnet_group_id" {
  description = "ID of the database subnet group"
  value       = aws_db_subnet_group.main.id
}

# NAT Gateway Outputs
output "nat_gateway_ids" {
  description = "IDs of the NAT Gateways"
  value       = var.enable_nat_gateway ? aws_nat_gateway.main[*].id : []
}

output "nat_gateway_public_ips" {
  description = "Public IPs of the NAT Gateways"
  value       = var.enable_nat_gateway ? aws_eip.nat[*].public_ip : []
}

# Route Table Outputs
output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "IDs of the private route tables"
  value       = aws_route_table.private[*].id
}

output "database_route_table_id" {
  description = "ID of the database route table"
  value       = aws_route_table.database.id
}

# Security Group Outputs
output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = var.enable_security_groups ? aws_security_group.alb[0].id : null
}

output "web_app_security_group_id" {
  description = "ID of the web application security group"
  value       = var.enable_security_groups ? aws_security_group.web_app[0].id : null
}

output "api_gateway_security_group_id" {
  description = "ID of the API gateway security group"
  value       = var.enable_security_groups ? aws_security_group.api_gateway[0].id : null
}

output "database_security_group_id" {
  description = "ID of the database security group"
  value       = var.enable_security_groups ? aws_security_group.database[0].id : null
}

output "eks_cluster_security_group_id" {
  description = "ID of the EKS cluster security group"
  value       = var.enable_security_groups ? aws_security_group.eks_cluster[0].id : null
}

output "eks_nodes_security_group_id" {
  description = "ID of the EKS worker nodes security group"
  value       = var.enable_security_groups ? aws_security_group.eks_nodes[0].id : null
}

# ============================================================================
# EKS Cluster Outputs
# ============================================================================

output "eks_cluster_id" {
  description = "ID of the EKS cluster"
  value       = aws_eks_cluster.main.id
}

output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.main.name
}

output "eks_cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.main.arn
}

output "eks_cluster_endpoint" {
  description = "Endpoint URL of the EKS cluster"
  value       = aws_eks_cluster.main.endpoint
}

output "eks_cluster_version" {
  description = "Kubernetes version of the EKS cluster"
  value       = aws_eks_cluster.main.version
}

output "eks_cluster_certificate_authority" {
  description = "Certificate authority data for the EKS cluster"
  value       = aws_eks_cluster.main.certificate_authority[0].data
  sensitive   = true
}

output "eks_cluster_identity_oidc_issuer" {
  description = "OIDC identity issuer for the EKS cluster"
  value       = aws_eks_cluster.main.identity[0].oidc[0].issuer
}

output "eks_cluster_platform_version" {
  description = "Platform version of the EKS cluster"
  value       = aws_eks_cluster.main.platform_version
}

output "eks_cluster_status" {
  description = "Status of the EKS cluster"
  value       = aws_eks_cluster.main.status
}

# EKS Node Groups
output "eks_node_group_general_arn" {
  description = "ARN of the general EKS node group"
  value       = aws_eks_node_group.general.arn
}

output "eks_node_group_general_status" {
  description = "Status of the general EKS node group"
  value       = aws_eks_node_group.general.status
}

output "eks_node_group_tenant_arn" {
  description = "ARN of the tenant workload EKS node group"
  value       = aws_eks_node_group.tenant_workloads.arn
}

output "eks_node_group_tenant_status" {
  description = "Status of the tenant workload EKS node group"
  value       = aws_eks_node_group.tenant_workloads.status
}

# EKS IAM Roles
output "eks_cluster_role_arn" {
  description = "ARN of the EKS cluster IAM role"
  value       = aws_iam_role.eks_cluster_role.arn
}

output "eks_node_group_role_arn" {
  description = "ARN of the EKS node group IAM role"
  value       = aws_iam_role.eks_node_group_role.arn
}

# EKS Encryption
output "eks_cluster_encryption_key_arn" {
  description = "ARN of the KMS key used for EKS cluster encryption"
  value       = aws_kms_key.cluster_encryption.arn
}

output "eks_cluster_encryption_key_id" {
  description = "ID of the KMS key used for EKS cluster encryption"
  value       = aws_kms_key.cluster_encryption.key_id
}

# EKS Add-ons
output "eks_addons_status" {
  description = "Status of EKS managed add-ons"
  value = var.enable_eks_addons ? {
    vpc_cni        = aws_eks_addon.vpc_cni[0].status
    coredns        = aws_eks_addon.coredns[0].status
    kube_proxy     = aws_eks_addon.kube_proxy[0].status
    ebs_csi_driver = aws_eks_addon.ebs_csi_driver[0].status
  } : {}
}

# OIDC Provider
output "eks_oidc_provider_arn" {
  description = "ARN of the EKS OIDC provider"
  value       = var.enable_eks_addons ? aws_iam_openid_connect_provider.eks[0].arn : null
}

output "eks_oidc_provider_url" {
  description = "URL of the EKS OIDC provider"
  value       = var.enable_eks_addons ? aws_iam_openid_connect_provider.eks[0].url : null
}

# kubectl Configuration
output "kubectl_config" {
  description = "kubectl configuration for the EKS cluster"
  value = {
    cluster_name             = aws_eks_cluster.main.name
    endpoint                 = aws_eks_cluster.main.endpoint
    certificate_authority    = aws_eks_cluster.main.certificate_authority[0].data
    region                   = var.aws_region
    role_arn                = aws_iam_role.eks_cluster_role.arn
  }
  sensitive = true
}

# Multi-Tenant Configuration
output "eks_multi_tenant_config" {
  description = "Multi-tenant configuration information"
  value = {
    cluster_name           = aws_eks_cluster.main.name
    general_node_group     = aws_eks_node_group.general.node_group_name
    tenant_node_group      = aws_eks_node_group.tenant_workloads.node_group_name
    encryption_enabled     = true
    encryption_key_arn     = aws_kms_key.cluster_encryption.arn
    oidc_issuer           = aws_eks_cluster.main.identity[0].oidc[0].issuer
    vpc_id                = aws_vpc.main.id
    private_subnet_ids    = aws_subnet.private[*].id
    security_group_ids    = var.enable_security_groups ? [aws_security_group.eks_cluster[0].id, aws_security_group.eks_nodes[0].id] : []
  }
}

# ============================================================================
# RDS Database Outputs
# ============================================================================

output "rds_instance_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.main.id
}

output "rds_instance_arn" {
  description = "RDS instance ARN"
  value       = aws_db_instance.main.arn
}

output "rds_instance_endpoint" {
  description = "RDS instance endpoint"
  value       = aws_db_instance.main.endpoint
  sensitive   = true
}

output "rds_instance_address" {
  description = "RDS instance address"
  value       = aws_db_instance.main.address
  sensitive   = true
}

output "rds_instance_port" {
  description = "RDS instance port"
  value       = aws_db_instance.main.port
}

output "rds_database_name" {
  description = "Name of the initial database"
  value       = aws_db_instance.main.db_name
}

output "rds_master_username" {
  description = "RDS master username"
  value       = aws_db_instance.main.username
  sensitive   = true
}

output "rds_instance_status" {
  description = "RDS instance status"
  value       = aws_db_instance.main.status
}

output "rds_instance_class" {
  description = "RDS instance class"
  value       = aws_db_instance.main.instance_class
}

output "rds_engine_version" {
  description = "RDS engine version"
  value       = aws_db_instance.main.engine_version
}

output "rds_multi_az" {
  description = "Whether Multi-AZ is enabled"
  value       = aws_db_instance.main.multi_az
}

output "rds_backup_retention_period" {
  description = "Backup retention period"
  value       = aws_db_instance.main.backup_retention_period
}

output "rds_backup_window" {
  description = "Backup window"
  value       = aws_db_instance.main.backup_window
}

output "rds_maintenance_window" {
  description = "Maintenance window"
  value       = aws_db_instance.main.maintenance_window
}

# Read Replica Outputs
output "rds_analytics_replica_id" {
  description = "Analytics read replica identifier"
  value       = var.create_read_replica ? aws_db_instance.analytics_replica[0].id : null
}

output "rds_analytics_replica_endpoint" {
  description = "Analytics read replica endpoint"
  value       = var.create_read_replica ? aws_db_instance.analytics_replica[0].endpoint : null
  sensitive   = true
}

output "rds_analytics_replica_address" {
  description = "Analytics read replica address"
  value       = var.create_read_replica ? aws_db_instance.analytics_replica[0].address : null
  sensitive   = true
}

# Database Security
output "rds_security_group_id" {
  description = "RDS security group ID"
  value       = var.enable_security_groups ? aws_security_group.rds[0].id : null
}

output "db_subnet_group_name" {
  description = "Database subnet group name"
  value       = aws_db_subnet_group.main.name
}

output "db_subnet_group_arn" {
  description = "Database subnet group ARN"
  value       = aws_db_subnet_group.main.arn
}

# KMS Encryption
output "rds_kms_key_id" {
  description = "KMS key ID for RDS encryption"
  value       = aws_kms_key.rds_encryption.key_id
}

output "rds_kms_key_arn" {
  description = "KMS key ARN for RDS encryption"
  value       = aws_kms_key.rds_encryption.arn
}

# Secrets Manager
output "db_credentials_secret_arn" {
  description = "ARN of the database credentials secret"
  value       = aws_secretsmanager_secret.db_credentials.arn
  sensitive   = true
}

output "db_analytics_credentials_secret_arn" {
  description = "ARN of the analytics database credentials secret"
  value       = var.create_read_replica ? aws_secretsmanager_secret.db_analytics_credentials[0].arn : null
  sensitive   = true
}

# Database Connection Information
output "database_connection_info" {
  description = "Database connection information for applications"
  value = {
    primary = {
      host                = aws_db_instance.main.address
      port                = aws_db_instance.main.port
      database            = aws_db_instance.main.db_name
      username            = aws_db_instance.main.username
      engine              = "postgres"
      engine_version      = aws_db_instance.main.engine_version
      multi_az           = aws_db_instance.main.multi_az
      encrypted          = true
      kms_key_id         = aws_kms_key.rds_encryption.key_id
      secret_arn         = aws_secretsmanager_secret.db_credentials.arn
    }
    analytics_replica = var.create_read_replica ? {
      host                = aws_db_instance.analytics_replica[0].address
      port                = aws_db_instance.analytics_replica[0].port
      database            = aws_db_instance.main.db_name
      username            = aws_db_instance.main.username
      engine              = "postgres"
      engine_version      = aws_db_instance.analytics_replica[0].engine_version
      encrypted          = true
      kms_key_id         = aws_kms_key.rds_encryption.key_id
      secret_arn         = aws_secretsmanager_secret.db_analytics_credentials[0].arn
    } : null
  }
  sensitive = true
}

# CloudWatch Monitoring
output "rds_cloudwatch_log_group" {
  description = "CloudWatch log group for RDS logs"
  value       = aws_cloudwatch_log_group.rds_logs.name
}

# Performance Insights
output "rds_performance_insights_enabled" {
  description = "Whether Performance Insights is enabled"
  value       = var.enable_performance_insights
}

# Multi-Tenant Database Configuration
output "database_multi_tenant_config" {
  description = "Multi-tenant database configuration"
  value = {
    primary_instance = {
      id                     = aws_db_instance.main.id
      endpoint              = aws_db_instance.main.endpoint
      port                  = aws_db_instance.main.port
      database_name         = aws_db_instance.main.db_name
      engine_version        = aws_db_instance.main.engine_version
      multi_az             = aws_db_instance.main.multi_az
      backup_retention     = aws_db_instance.main.backup_retention_period
      performance_insights = var.enable_performance_insights
    }
    analytics_replica = var.create_read_replica ? {
      id                     = aws_db_instance.analytics_replica[0].id
      endpoint              = aws_db_instance.analytics_replica[0].endpoint
      port                  = aws_db_instance.analytics_replica[0].port
      database_name         = aws_db_instance.main.db_name
      engine_version        = aws_db_instance.analytics_replica[0].engine_version
      performance_insights = var.enable_performance_insights
    } : null
    security = {
      subnet_group_name     = aws_db_subnet_group.main.name
      security_group_id     = var.enable_security_groups ? aws_security_group.rds[0].id : null
      kms_key_arn          = aws_kms_key.rds_encryption.arn
      encryption_enabled   = true
    }
    monitoring = {
      cloudwatch_log_group  = aws_cloudwatch_log_group.rds_logs.name
      enhanced_monitoring   = var.rds_monitoring_interval > 0
      performance_insights  = var.enable_performance_insights
    }
    secrets = {
      primary_credentials   = aws_secretsmanager_secret.db_credentials.arn
      analytics_credentials = var.create_read_replica ? aws_secretsmanager_secret.db_analytics_credentials[0].arn : null
    }
  }
  sensitive = true
}

output "bastion_security_group_id" {
  description = "ID of the bastion host security group"
  value       = var.enable_security_groups ? aws_security_group.bastion[0].id : null
}

output "monitoring_security_group_id" {
  description = "ID of the monitoring services security group"
  value       = var.enable_security_groups ? aws_security_group.monitoring[0].id : null
}

# VPC Endpoints
output "s3_vpc_endpoint_id" {
  description = "ID of the S3 VPC endpoint"
  value       = aws_vpc_endpoint.s3.id
}

output "dynamodb_vpc_endpoint_id" {
  description = "ID of the DynamoDB VPC endpoint"
  value       = aws_vpc_endpoint.dynamodb.id
}

# Flow Logs
output "vpc_flow_logs_log_group_name" {
  description = "Name of the VPC Flow Logs CloudWatch log group"
  value       = var.enable_flow_logs ? aws_cloudwatch_log_group.vpc_flow_logs[0].name : null
}

output "vpc_flow_logs_id" {
  description = "ID of the VPC Flow Logs"
  value       = var.enable_flow_logs ? aws_flow_log.vpc[0].id : null
}

# CloudTrail
output "cloudtrail_name" {
  description = "Name of the CloudTrail"
  value       = var.enable_cloudtrail ? aws_cloudtrail.main[0].name : null
}

output "cloudtrail_s3_bucket" {
  description = "S3 bucket for CloudTrail logs"
  value       = var.enable_cloudtrail ? aws_s3_bucket.cloudtrail[0].bucket : null
}

# Multi-tenancy Information
output "tenant_isolation_level" {
  description = "Level of tenant isolation configured"
  value       = var.tenant_isolation_level
}

output "max_tenants_supported" {
  description = "Maximum number of tenants this infrastructure can support"
  value       = var.max_tenants
}

# Network Configuration Summary
output "network_configuration" {
  description = "Summary of network configuration"
  value = {
    vpc_id             = aws_vpc.main.id
    vpc_cidr           = aws_vpc.main.cidr_block
    availability_zones = local.azs
    public_subnets     = length(aws_subnet.public)
    private_subnets    = length(aws_subnet.private)
    database_subnets   = length(aws_subnet.database)
    nat_gateways       = var.enable_nat_gateway ? length(aws_nat_gateway.main) : 0
    security_groups    = var.enable_security_groups ? 8 : 0
    flow_logs_enabled  = var.enable_flow_logs
    cloudtrail_enabled = var.enable_cloudtrail
    tenant_isolation   = var.tenant_isolation_level
    environment        = var.environment
  }
}

# Resource Tags
output "common_tags" {
  description = "Common tags applied to all resources"
  value       = local.common_tags
}

# Cost Optimization Information
output "cost_optimization_features" {
  description = "Cost optimization features enabled"
  value = {
    single_nat_gateway       = var.single_nat_gateway
    vpc_endpoints_enabled    = true
    flow_logs_retention      = var.flow_logs_retention_days
    environment_based_sizing = var.environment
  }
}

# Security Features
output "security_features" {
  description = "Security features enabled"
  value = {
    security_groups_enabled = var.enable_security_groups
    flow_logs_enabled       = var.enable_flow_logs
    cloudtrail_enabled      = var.enable_cloudtrail
    vpc_endpoints_enabled   = true
    isolated_database_tier  = true
    multi_az_setup          = true
  }
}

# Compliance Information
output "compliance_features" {
  description = "Compliance and audit features"
  value = {
    cloudtrail_enabled   = var.enable_cloudtrail
    flow_logs_enabled    = var.enable_flow_logs
    encrypted_storage    = var.enable_cloudtrail
    audit_logging        = true
    network_segmentation = true
    data_isolation       = var.tenant_isolation_level
  }
}