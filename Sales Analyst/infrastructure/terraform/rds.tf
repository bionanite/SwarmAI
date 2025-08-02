# ============================================================================
# Sales Analytics Platform - RDS PostgreSQL Configuration
# Task 1.2.1: RDS PostgreSQL Deployment with Multi-AZ
# ============================================================================

# ----------------------------------------------------------------------------
# Database Subnet Group
# ----------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name       = "${local.project_prefix}-db-subnet-group"
  subnet_ids = aws_subnet.database[*].id

  tags = merge(local.common_tags, {
    Name = "${local.project_prefix}-db-subnet-group"
    Type = "database"
  })
}

# ----------------------------------------------------------------------------
# Database Parameter Group (PostgreSQL 15)
# ----------------------------------------------------------------------------
resource "aws_db_parameter_group" "main" {
  family = "postgres15"
  name   = "${local.project_prefix}-db-params"

  # Performance optimization parameters
  parameter {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements,pg_hint_plan"
  }

  parameter {
    name  = "log_statement"
    value = "all"
  }

  parameter {
    name  = "log_min_duration_statement"
    value = "1000" # Log queries taking longer than 1 second
  }

  parameter {
    name  = "log_checkpoints"
    value = "1"
  }

  parameter {
    name  = "log_connections"
    value = "1"
  }

  parameter {
    name  = "log_disconnections"
    value = "1"
  }

  parameter {
    name  = "log_lock_waits"
    value = "1"
  }

  parameter {
    name  = "log_temp_files"
    value = "0"
  }

  parameter {
    name  = "track_activity_query_size"
    value = "2048"
  }

  parameter {
    name  = "track_io_timing"
    value = "1"
  }

  # Multi-tenant optimization
  parameter {
    name  = "row_security"
    value = "1"
  }

  parameter {
    name  = "max_connections"
    value = var.rds_max_connections
  }

  parameter {
    name  = "shared_buffers"
    value = "{DBInstanceClassMemory/4}" # 25% of instance memory
  }

  parameter {
    name  = "effective_cache_size"
    value = "{DBInstanceClassMemory*3/4}" # 75% of instance memory
  }

  parameter {
    name  = "maintenance_work_mem"
    value = "2097152" # 2GB
  }

  parameter {
    name  = "checkpoint_completion_target"
    value = "0.9"
  }

  parameter {
    name  = "wal_buffers"
    value = "16384" # 16MB
  }

  parameter {
    name  = "default_statistics_target"
    value = "100"
  }

  parameter {
    name  = "random_page_cost"
    value = "1.1" # SSD optimization
  }

  tags = local.common_tags
}

# ----------------------------------------------------------------------------
# Database Option Group (for extensions)
# ----------------------------------------------------------------------------
resource "aws_db_option_group" "main" {
  name                     = "${local.project_prefix}-db-options"
  option_group_description = "Option group for Sales Analytics PostgreSQL"
  engine_name              = "postgres"
  major_engine_version     = "15"

  tags = local.common_tags
}

# ----------------------------------------------------------------------------
# KMS Key for RDS Encryption
# ----------------------------------------------------------------------------
resource "aws_kms_key" "rds_encryption" {
  description             = "KMS key for RDS encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow RDS to use the key"
        Effect = "Allow"
        Principal = {
          Service = "rds.amazonaws.com"
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey",
          "kms:CreateGrant",
          "kms:ListGrants",
          "kms:RevokeGrant"
        ]
        Resource = "*"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.project_prefix}-rds-key"
  })
}

resource "aws_kms_alias" "rds_encryption" {
  name          = "alias/${local.project_prefix}-rds-key"
  target_key_id = aws_kms_key.rds_encryption.key_id
}

# ----------------------------------------------------------------------------
# Primary RDS Instance (Multi-AZ)
# ----------------------------------------------------------------------------
resource "aws_db_instance" "main" {
  # Basic Configuration
  identifier     = "${local.project_prefix}-db"
  engine         = "postgres"
  engine_version = var.rds_engine_version
  instance_class = var.rds_instance_class

  # Database Configuration
  db_name  = var.rds_database_name
  username = var.rds_master_username
  password = var.rds_master_password
  port     = 5432

  # Storage Configuration
  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id           = aws_kms_key.rds_encryption.arn

  # High Availability
  multi_az = var.rds_multi_az

  # Network and Security
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = var.enable_security_groups ? [aws_security_group.rds[0].id] : []
  publicly_accessible    = false

  # Parameter and Option Groups
  parameter_group_name = aws_db_parameter_group.main.name
  option_group_name    = aws_db_option_group.main.name

  # Backup Configuration
  backup_retention_period = var.rds_backup_retention_period
  backup_window          = var.rds_backup_window
  maintenance_window     = var.rds_maintenance_window
  copy_tags_to_snapshot  = true
  delete_automated_backups = false

  # Point-in-time recovery
  enabled_cloudwatch_logs_exports = ["postgresql"]

  # Performance Insights
  performance_insights_enabled          = var.enable_performance_insights
  performance_insights_retention_period = var.performance_insights_retention
  performance_insights_kms_key_id      = var.enable_performance_insights ? aws_kms_key.rds_encryption.arn : null

  # Monitoring
  monitoring_interval = var.rds_monitoring_interval
  monitoring_role_arn = var.rds_monitoring_interval > 0 ? aws_iam_role.rds_enhanced_monitoring[0].arn : null

  # Deletion Protection
  deletion_protection = var.rds_deletion_protection
  skip_final_snapshot = !var.rds_deletion_protection
  final_snapshot_identifier = var.rds_deletion_protection ? "${local.project_prefix}-db-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}" : null

  # Auto Minor Version Upgrade
  auto_minor_version_upgrade = var.rds_auto_minor_version_upgrade

  tags = merge(local.common_tags, {
    Name        = "${local.project_prefix}-primary-db"
    Type        = "primary"
    Environment = var.environment
  })

  depends_on = [
    aws_cloudwatch_log_group.rds_logs
  ]
}

# ----------------------------------------------------------------------------
# Read Replica for Analytics Workload
# ----------------------------------------------------------------------------
resource "aws_db_instance" "analytics_replica" {
  count = var.create_read_replica ? 1 : 0

  # Basic Configuration
  identifier             = "${local.project_prefix}-analytics-replica"
  replicate_source_db    = aws_db_instance.main.identifier
  instance_class         = var.read_replica_instance_class
  publicly_accessible    = false

  # Storage (inherited from source)
  storage_encrypted = true
  kms_key_id       = aws_kms_key.rds_encryption.arn

  # Parameter Group (optimized for read workloads)
  parameter_group_name = aws_db_parameter_group.analytics_replica[0].name

  # Performance Insights
  performance_insights_enabled          = var.enable_performance_insights
  performance_insights_retention_period = var.performance_insights_retention
  performance_insights_kms_key_id      = var.enable_performance_insights ? aws_kms_key.rds_encryption.arn : null

  # Monitoring
  monitoring_interval = var.rds_monitoring_interval
  monitoring_role_arn = var.rds_monitoring_interval > 0 ? aws_iam_role.rds_enhanced_monitoring[0].arn : null

  # Auto Minor Version Upgrade
  auto_minor_version_upgrade = var.rds_auto_minor_version_upgrade

  tags = merge(local.common_tags, {
    Name        = "${local.project_prefix}-analytics-replica"
    Type        = "replica"
    Purpose     = "analytics"
    Environment = var.environment
  })
}

# ----------------------------------------------------------------------------
# Parameter Group for Analytics Replica (Read-optimized)
# ----------------------------------------------------------------------------
resource "aws_db_parameter_group" "analytics_replica" {
  count = var.create_read_replica ? 1 : 0

  family = "postgres15"
  name   = "${local.project_prefix}-analytics-replica-params"

  # Read-optimized parameters
  parameter {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements"
  }

  parameter {
    name  = "max_connections"
    value = var.replica_max_connections
  }

  parameter {
    name  = "shared_buffers"
    value = "{DBInstanceClassMemory/3}" # More cache for read workloads
  }

  parameter {
    name  = "effective_cache_size"
    value = "{DBInstanceClassMemory*3/4}"
  }

  parameter {
    name  = "random_page_cost"
    value = "1.1"
  }

  parameter {
    name  = "work_mem"
    value = "524288" # 512MB for complex analytics queries
  }

  parameter {
    name  = "maintenance_work_mem"
    value = "1048576" # 1GB
  }

  parameter {
    name  = "default_statistics_target"
    value = "500" # More detailed statistics for analytics
  }

  parameter {
    name  = "constraint_exclusion"
    value = "partition"
  }

  tags = local.common_tags
}

# ----------------------------------------------------------------------------
# Enhanced Monitoring IAM Role
# ----------------------------------------------------------------------------
resource "aws_iam_role" "rds_enhanced_monitoring" {
  count = var.rds_monitoring_interval > 0 ? 1 : 0

  name = "${local.project_prefix}-rds-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "rds_enhanced_monitoring" {
  count = var.rds_monitoring_interval > 0 ? 1 : 0

  role       = aws_iam_role.rds_enhanced_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

# ----------------------------------------------------------------------------
# CloudWatch Log Groups
# ----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "rds_logs" {
  name              = "/aws/rds/instance/${local.project_prefix}-db/postgresql"
  retention_in_days = var.cloudwatch_logs_retention_days
  kms_key_id       = aws_kms_key.rds_encryption.arn

  tags = local.common_tags
}

# ----------------------------------------------------------------------------
# CloudWatch Alarms for Database Monitoring
# ----------------------------------------------------------------------------

# CPU Utilization Alarm
resource "aws_cloudwatch_metric_alarm" "rds_cpu_utilization" {
  alarm_name          = "${local.project_prefix}-rds-cpu-utilization"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "CPUUtilization"
  namespace          = "AWS/RDS"
  period             = "300"
  statistic          = "Average"
  threshold          = "80"
  alarm_description  = "This metric monitors RDS CPU utilization"
  alarm_actions      = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

# Database Connections Alarm
resource "aws_cloudwatch_metric_alarm" "rds_database_connections" {
  alarm_name          = "${local.project_prefix}-rds-database-connections"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "DatabaseConnections"
  namespace          = "AWS/RDS"
  period             = "300"
  statistic          = "Average"
  threshold          = var.rds_max_connections * 0.8 # 80% of max connections
  alarm_description  = "This metric monitors RDS database connections"
  alarm_actions      = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

# Free Storage Space Alarm
resource "aws_cloudwatch_metric_alarm" "rds_free_storage_space" {
  alarm_name          = "${local.project_prefix}-rds-free-storage-space"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "FreeStorageSpace"
  namespace          = "AWS/RDS"
  period             = "300"
  statistic          = "Average"
  threshold          = "10737418240" # 10GB in bytes
  alarm_description  = "This metric monitors RDS free storage space"
  alarm_actions      = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

# Read Latency Alarm
resource "aws_cloudwatch_metric_alarm" "rds_read_latency" {
  alarm_name          = "${local.project_prefix}-rds-read-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "ReadLatency"
  namespace          = "AWS/RDS"
  period             = "300"
  statistic          = "Average"
  threshold          = "0.2" # 200ms
  alarm_description  = "This metric monitors RDS read latency"
  alarm_actions      = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

# Write Latency Alarm
resource "aws_cloudwatch_metric_alarm" "rds_write_latency" {
  alarm_name          = "${local.project_prefix}-rds-write-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "WriteLatency"
  namespace          = "AWS/RDS"
  period             = "300"
  statistic          = "Average"
  threshold          = "0.2" # 200ms
  alarm_description  = "This metric monitors RDS write latency"
  alarm_actions      = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

# ----------------------------------------------------------------------------
# Database Secrets Manager for Credentials
# ----------------------------------------------------------------------------
resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "${local.project_prefix}-db-credentials"
  description             = "Database credentials for Sales Analytics Platform"
  recovery_window_in_days = var.environment == "prod" ? 30 : 0

  tags = local.common_tags
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.rds_master_username
    password = var.rds_master_password
    engine   = "postgres"
    host     = aws_db_instance.main.address
    port     = aws_db_instance.main.port
    dbname   = aws_db_instance.main.db_name
  })
}

# Read replica credentials (if created)
resource "aws_secretsmanager_secret" "db_analytics_credentials" {
  count = var.create_read_replica ? 1 : 0

  name                    = "${local.project_prefix}-db-analytics-credentials"
  description             = "Analytics read replica credentials"
  recovery_window_in_days = var.environment == "prod" ? 30 : 0

  tags = local.common_tags
}

resource "aws_secretsmanager_secret_version" "db_analytics_credentials" {
  count = var.create_read_replica ? 1 : 0

  secret_id = aws_secretsmanager_secret.db_analytics_credentials[0].id
  secret_string = jsonencode({
    username = var.rds_master_username
    password = var.rds_master_password
    engine   = "postgres"
    host     = aws_db_instance.analytics_replica[0].address
    port     = aws_db_instance.analytics_replica[0].port
    dbname   = aws_db_instance.main.db_name
  })
}

# ----------------------------------------------------------------------------
# Database Security Group (if security groups are enabled)
# ----------------------------------------------------------------------------
resource "aws_security_group" "rds" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.project_prefix}-rds-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for RDS PostgreSQL database"

  # Allow PostgreSQL access from EKS worker nodes
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    security_groups = [aws_security_group.eks_nodes[0].id]
    description = "PostgreSQL access from EKS nodes"
  }

  # Allow PostgreSQL access from private subnets (for applications)
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = aws_subnet.private[*].cidr_block
    description = "PostgreSQL access from private subnets"
  }

  # Allow PostgreSQL access from specific management IPs (if provided)
  dynamic "ingress" {
    for_each = var.database_admin_cidr_blocks
    content {
      from_port   = 5432
      to_port     = 5432
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "PostgreSQL admin access"
    }
  }

  # Outbound rules (for maintenance, backups, etc.)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(local.common_tags, {
    Name = "${local.project_prefix}-rds-sg"
    Type = "database"
  })

  lifecycle {
    create_before_destroy = true
  }
}