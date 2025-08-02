# 🗄️ Database Administration Guide

## Sales Analytics Platform - PostgreSQL RDS Management

**Version**: 1.0  
**Date**: December 2024  
**Task**: 1.2.1 - RDS PostgreSQL Deployment  

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Deployment](#deployment)
4. [Configuration](#configuration)
5. [Monitoring](#monitoring)
6. [Backup & Recovery](#backup--recovery)
7. [Performance Tuning](#performance-tuning)
8. [Security](#security)
9. [Troubleshooting](#troubleshooting)
10. [Maintenance](#maintenance)

---

## 🏗️ Overview

### Database Architecture

The Sales Analytics Platform uses Amazon RDS PostgreSQL 15.4 with the following configuration:

- **Primary Database**: Multi-AZ deployment for high availability
- **Read Replica**: Dedicated analytics workload processing
- **Encryption**: End-to-end encryption with AWS KMS
- **Backup**: Automated backups with point-in-time recovery
- **Monitoring**: CloudWatch, Performance Insights, Enhanced Monitoring

### Multi-Tenant Design

```
┌─────────────────────────────────────────────────┐
│              RDS PostgreSQL Cluster             │
├─────────────────────────────────────────────────┤
│  Primary Instance (Multi-AZ)                   │
│  ├── Tenant A Data (RLS Isolated)              │
│  ├── Tenant B Data (RLS Isolated)              │
│  └── Tenant C Data (RLS Isolated)              │
│                                                 │
│  Analytics Replica (Read-Only)                 │
│  ├── Optimized for Analytics Queries           │
│  ├── Larger Instance Size                      │
│  └── Extended Statistics Collection            │
└─────────────────────────────────────────────────┘
```

### Key Features

- **Row-Level Security (RLS)**: Complete tenant data isolation
- **Automatic Scaling**: Storage auto-scaling up to configured limits
- **Performance Insights**: Query performance monitoring and optimization
- **Comprehensive Logging**: All database activities logged to CloudWatch
- **Security Hardening**: Encrypted storage, transit, and credential management

---

## 🚀 Deployment

### Prerequisites

```bash
# Required tools
- Terraform 1.6.0+
- AWS CLI 2.0+
- PostgreSQL Client (psql)
- jq for JSON processing
```

### Quick Deployment

```bash
# 1. Deploy infrastructure and database
./infrastructure/scripts/deploy-database.sh deploy dev

# 2. Test deployment
./infrastructure/scripts/test-database.sh dev all

# 3. Apply schema (if not done automatically)
./infrastructure/scripts/deploy-database.sh schema dev
```

### Manual Deployment Steps

#### 1. Infrastructure Deployment

```bash
cd infrastructure/terraform

# Initialize Terraform
terraform init

# Select environment workspace
terraform workspace select dev  # or staging/prod

# Plan deployment
terraform plan -var-file="environments/dev/terraform.tfvars" -target="aws_db_instance.main"

# Apply deployment
terraform apply -target="aws_db_instance.main"
```

#### 2. Database Configuration

```bash
# Get database credentials
aws secretsmanager get-secret-value \
  --secret-id $(terraform output -raw db_credentials_secret_arn) \
  --query SecretString --output text | jq .

# Connect to database
psql "postgresql://username:password@endpoint:5432/database?sslmode=require"
```

#### 3. Schema Application

```bash
# Apply the complete schema
psql "postgresql://..." -f DATABASE_SCHEMA.sql

# Verify schema application
psql "postgresql://..." -c "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public';"
```

---

## ⚙️ Configuration

### Environment-Specific Settings

#### Development Environment
```yaml
Instance Class: db.t3.micro
Storage: 20GB (auto-scaling to 100GB)
Multi-AZ: Disabled (cost optimization)
Backup Retention: 3 days
Performance Insights: Disabled
Enhanced Monitoring: Disabled
```

#### Staging Environment
```yaml
Instance Class: db.t3.small
Storage: 50GB (auto-scaling to 500GB)
Multi-AZ: Enabled
Backup Retention: 7 days
Performance Insights: Enabled (7 days)
Enhanced Monitoring: 60 seconds
Read Replica: Enabled
```

#### Production Environment
```yaml
Instance Class: db.r6g.large
Storage: 100GB (auto-scaling to 1TB)
Multi-AZ: Enabled
Backup Retention: 30 days
Performance Insights: Enabled (731 days)
Enhanced Monitoring: 15 seconds
Read Replica: db.r6g.xlarge (analytics)
```

### Parameter Groups

#### Primary Database Parameters
```sql
-- Performance optimization
shared_preload_libraries = 'pg_stat_statements,pg_hint_plan'
max_connections = 100-500 (environment dependent)
shared_buffers = 25% of instance memory
effective_cache_size = 75% of instance memory

-- Logging and monitoring
log_statement = 'all'
log_min_duration_statement = 1000
log_checkpoints = on
log_connections = on
log_disconnections = on

-- Multi-tenant optimization
row_security = on
track_activity_query_size = 2048
track_io_timing = on
```

#### Analytics Replica Parameters
```sql
-- Read-optimized settings
work_mem = 512MB
maintenance_work_mem = 1GB
default_statistics_target = 500
constraint_exclusion = partition
random_page_cost = 1.1 (SSD optimization)
```

---

## 📊 Monitoring

### CloudWatch Metrics

#### Primary Metrics to Monitor

| Metric | Threshold | Action |
|--------|-----------|--------|
| CPUUtilization | > 80% | Scale up or optimize queries |
| DatabaseConnections | > 80% of max | Investigate connection pooling |
| FreeStorageSpace | < 10GB | Enable auto-scaling or cleanup |
| ReadLatency | > 200ms | Check for I/O bottlenecks |
| WriteLatency | > 200ms | Check for I/O bottlenecks |

#### Custom Dashboards

```bash
# Create CloudWatch dashboard
aws cloudwatch put-dashboard --dashboard-name "SalesAnalytics-DB-${ENV}" --dashboard-body '{
  "widgets": [
    {
      "type": "metric",
      "properties": {
        "metrics": [
          ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", "sales-analytics-dev-db"],
          [".", "DatabaseConnections", ".", "."],
          [".", "FreeStorageSpace", ".", "."]
        ],
        "period": 300,
        "stat": "Average",
        "region": "us-west-2",
        "title": "Database Overview"
      }
    }
  ]
}'
```

### Performance Insights

#### Query Performance Analysis
```sql
-- Top queries by total time
SELECT 
    query,
    calls,
    total_time,
    mean_time,
    rows
FROM pg_stat_statements 
ORDER BY total_time DESC 
LIMIT 10;

-- Slow queries
SELECT 
    query,
    calls,
    total_time,
    mean_time
FROM pg_stat_statements 
WHERE mean_time > 1000  -- > 1 second
ORDER BY mean_time DESC;
```

#### Connection Monitoring
```sql
-- Active connections by database
SELECT 
    datname,
    count(*) as connection_count,
    max(backend_start) as oldest_connection
FROM pg_stat_activity 
GROUP BY datname;

-- Long-running queries
SELECT 
    pid,
    datname,
    usename,
    query_start,
    state,
    query
FROM pg_stat_activity 
WHERE state = 'active' 
AND query_start < NOW() - INTERVAL '5 minutes';
```

### Alerts Configuration

#### Critical Alerts
```bash
# CPU Utilization Alert
aws cloudwatch put-metric-alarm \
  --alarm-name "RDS-HighCPU-${ENV}" \
  --alarm-description "RDS CPU utilization is high" \
  --metric-name CPUUtilization \
  --namespace AWS/RDS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2 \
  --dimensions Name=DBInstanceIdentifier,Value=sales-analytics-${ENV}-db

# Storage Space Alert  
aws cloudwatch put-metric-alarm \
  --alarm-name "RDS-LowStorage-${ENV}" \
  --alarm-description "RDS free storage is low" \
  --metric-name FreeStorageSpace \
  --namespace AWS/RDS \
  --statistic Average \
  --period 300 \
  --threshold 10737418240 \
  --comparison-operator LessThanThreshold \
  --evaluation-periods 2 \
  --dimensions Name=DBInstanceIdentifier,Value=sales-analytics-${ENV}-db
```

---

## 💾 Backup & Recovery

### Automated Backups

#### Configuration
- **Backup Window**: 03:00-04:00 UTC (configurable)
- **Retention Period**: 3-30 days (environment dependent)
- **Point-in-Time Recovery**: Enabled
- **Cross-Region Backup**: Enabled for production

#### Manual Snapshots
```bash
# Create manual snapshot
aws rds create-db-snapshot \
  --db-instance-identifier sales-analytics-${ENV}-db \
  --db-snapshot-identifier manual-snapshot-$(date +%Y%m%d-%H%M%S)

# List snapshots
aws rds describe-db-snapshots \
  --db-instance-identifier sales-analytics-${ENV}-db

# Restore from snapshot
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier sales-analytics-${ENV}-restored \
  --db-snapshot-identifier snapshot-id
```

### Point-in-Time Recovery

#### Recovery Procedures
```bash
# Restore to specific time
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier sales-analytics-${ENV}-db \
  --target-db-instance-identifier sales-analytics-${ENV}-pitr \
  --restore-time "2024-12-15T14:30:00.000Z"

# Restore to latest restorable time
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier sales-analytics-${ENV}-db \
  --target-db-instance-identifier sales-analytics-${ENV}-latest \
  --use-latest-restorable-time
```

### Logical Backups

#### Database-Level Backup
```bash
# Full database backup
pg_dump "postgresql://user:pass@host:port/db?sslmode=require" \
  --verbose --format=custom --file=sales_analytics_$(date +%Y%m%d).backup

# Schema-only backup
pg_dump "postgresql://user:pass@host:port/db?sslmode=require" \
  --schema-only --file=schema_backup_$(date +%Y%m%d).sql

# Tenant-specific backup
pg_dump "postgresql://user:pass@host:port/db?sslmode=require" \
  --table=tenants --table=users --table=products \
  --where="tenant_id='tenant-uuid'" \
  --file=tenant_backup.sql
```

#### Restore Procedures
```bash
# Restore from custom format
pg_restore --verbose --clean --no-acl --no-owner \
  --dbname="postgresql://user:pass@host:port/db?sslmode=require" \
  sales_analytics_backup.backup

# Restore schema only
psql "postgresql://user:pass@host:port/db?sslmode=require" \
  -f schema_backup.sql
```

---

## ⚡ Performance Tuning

### Query Optimization

#### Index Management
```sql
-- Check index usage
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
WHERE idx_scan = 0;  -- Unused indexes

-- Create performance indexes
CREATE INDEX CONCURRENTLY idx_sales_tenant_date 
ON sales_transactions(tenant_id, transaction_date DESC);

CREATE INDEX CONCURRENTLY idx_products_tenant_search 
ON products USING gin(to_tsvector('english', title));
```

#### Query Analysis
```sql
-- Analyze query performance
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM sales_transactions 
WHERE tenant_id = 'uuid' 
AND transaction_date >= '2024-01-01';

-- Update table statistics
ANALYZE sales_transactions;
VACUUM ANALYZE products;
```

### Connection Pooling

#### PgBouncer Configuration
```ini
[databases]
salesanalytics_prod = host=endpoint port=5432 dbname=salesanalytics
salesanalytics_staging = host=endpoint port=5432 dbname=salesanalytics_staging

[pgbouncer]
pool_mode = transaction
max_client_conn = 1000
default_pool_size = 25
server_round_robin = 1
ignore_startup_parameters = extra_float_digits
```

### Partitioning Strategy

#### Implement Time-Based Partitioning
```sql
-- Create monthly partitions for sales_transactions
CREATE TABLE sales_transactions_y2024m12 PARTITION OF sales_transactions
FOR VALUES FROM ('2024-12-01') TO ('2025-01-01');

-- Automated partition creation function
CREATE OR REPLACE FUNCTION create_monthly_partition(table_name text, start_date date)
RETURNS void AS $$
DECLARE
    partition_name text;
    end_date date;
BEGIN
    partition_name := table_name || '_y' || EXTRACT(year FROM start_date) || 'm' || LPAD(EXTRACT(month FROM start_date)::text, 2, '0');
    end_date := start_date + INTERVAL '1 month';
    
    EXECUTE format('CREATE TABLE %I PARTITION OF %I FOR VALUES FROM (%L) TO (%L)',
                   partition_name, table_name, start_date, end_date);
END;
$$ LANGUAGE plpgsql;
```

---

## 🔒 Security

### Access Control

#### User Management
```sql
-- Create application users
CREATE USER app_production WITH PASSWORD 'secure_password';
GRANT CONNECT ON DATABASE salesanalytics TO app_production;
GRANT USAGE ON SCHEMA public TO app_production;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_production;

-- Create read-only analytics user
CREATE USER analytics_readonly WITH PASSWORD 'analytics_password';
GRANT CONNECT ON DATABASE salesanalytics TO analytics_readonly;
GRANT USAGE ON SCHEMA public TO analytics_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analytics_readonly;

-- Revoke unnecessary permissions
REVOKE ALL ON SCHEMA public FROM public;
```

#### Row-Level Security
```sql
-- Enable RLS on all tenant tables
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_transactions ENABLE ROW LEVEL SECURITY;

-- Create tenant isolation policy
CREATE POLICY tenant_isolation ON products
FOR ALL TO authenticated
USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

-- Super admin bypass policy
CREATE POLICY super_admin_bypass ON products
FOR ALL TO authenticated
USING (EXISTS (
    SELECT 1 FROM users 
    WHERE users.user_id = current_setting('app.current_user_id')::UUID 
    AND users.role = 'super_admin'
));
```

### Encryption

#### Encryption at Rest
- **Storage Encryption**: AES-256 encryption using AWS KMS
- **Backup Encryption**: Automated backup encryption
- **Snapshot Encryption**: Manual snapshots encrypted

#### Encryption in Transit
- **SSL/TLS**: Required for all connections
- **Certificate Validation**: SSL certificates managed by AWS

#### Key Management
```bash
# Rotate KMS key
aws kms put-key-policy \
  --key-id alias/sales-analytics-rds-key \
  --policy-name default \
  --policy file://key-policy.json

# Check encryption status
aws rds describe-db-instances \
  --db-instance-identifier sales-analytics-prod-db \
  --query 'DBInstances[0].StorageEncrypted'
```

### Audit Logging

#### CloudWatch Logs Configuration
- **PostgreSQL Logs**: All queries, connections, errors
- **Log Retention**: 3-90 days (environment dependent)
- **Log Analysis**: CloudWatch Insights queries

#### Audit Queries
```sql
-- Monitor login attempts
SELECT 
    timestamp,
    message
FROM postgres_log 
WHERE message LIKE '%authentication%' 
AND timestamp > NOW() - INTERVAL '1 hour';

-- Track DDL changes
SELECT 
    timestamp,
    message
FROM postgres_log 
WHERE message LIKE '%CREATE%' 
   OR message LIKE '%ALTER%' 
   OR message LIKE '%DROP%';
```

---

## 🔧 Troubleshooting

### Common Issues

#### High CPU Usage
```sql
-- Identify expensive queries
SELECT 
    query,
    calls,
    total_time,
    mean_time,
    (total_time / sum(total_time) OVER()) * 100 as percentage
FROM pg_stat_statements 
ORDER BY total_time DESC 
LIMIT 10;

-- Check for locks
SELECT 
    blocked_locks.pid AS blocked_pid,
    blocked_activity.usename AS blocked_user,
    blocking_locks.pid AS blocking_pid,
    blocking_activity.usename AS blocking_user,
    blocked_activity.query AS blocked_statement,
    blocking_activity.query AS current_statement_in_blocking_process
FROM pg_catalog.pg_locks blocked_locks
JOIN pg_catalog.pg_stat_activity blocked_activity ON blocked_activity.pid = blocked_locks.pid
JOIN pg_catalog.pg_locks blocking_locks ON blocking_locks.locktype = blocked_locks.locktype
JOIN pg_catalog.pg_stat_activity blocking_activity ON blocking_activity.pid = blocking_locks.pid
WHERE NOT blocked_locks.granted;
```

#### Connection Issues
```sql
-- Check connection limits
SELECT 
    setting AS max_connections,
    (SELECT count(*) FROM pg_stat_activity) AS current_connections,
    (SELECT count(*) FROM pg_stat_activity WHERE state = 'active') AS active_connections
FROM pg_settings 
WHERE name = 'max_connections';

-- Kill problematic connections
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity 
WHERE state = 'idle in transaction'
AND query_start < NOW() - INTERVAL '1 hour';
```

#### Storage Issues
```bash
# Check storage usage
aws rds describe-db-instances \
  --db-instance-identifier sales-analytics-prod-db \
  --query 'DBInstances[0].[AllocatedStorage,MaxAllocatedStorage,StorageType]'

# Check for storage auto-scaling events
aws logs filter-log-events \
  --log-group-name /aws/rds/instance/sales-analytics-prod-db/postgresql \
  --filter-pattern "storage"
```

### Recovery Procedures

#### Database Recovery
```bash
# 1. Identify the issue
aws rds describe-db-instances \
  --db-instance-identifier sales-analytics-prod-db \
  --query 'DBInstances[0].DBInstanceStatus'

# 2. Check recent events
aws rds describe-events \
  --source-identifier sales-analytics-prod-db \
  --source-type db-instance

# 3. Restore if necessary
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier sales-analytics-prod-db \
  --target-db-instance-identifier sales-analytics-prod-recovery \
  --restore-time "2024-12-15T14:30:00.000Z"
```

#### Failover Procedures
```bash
# Manual failover (Multi-AZ)
aws rds reboot-db-instance \
  --db-instance-identifier sales-analytics-prod-db \
  --force-failover

# Check failover status
aws rds describe-events \
  --source-identifier sales-analytics-prod-db \
  --source-type db-instance \
  --start-time $(date -d '1 hour ago' -u +%Y-%m-%dT%H:%M:%S)
```

---

## 🛠️ Maintenance

### Routine Maintenance Tasks

#### Daily Tasks
```bash
# Check database status
./infrastructure/scripts/test-database.sh prod connectivity

# Monitor slow queries
psql "postgresql://..." -c "
SELECT query, calls, total_time, mean_time 
FROM pg_stat_statements 
WHERE mean_time > 5000 
ORDER BY mean_time DESC;"

# Check storage usage
aws cloudwatch get-metric-statistics \
  --namespace AWS/RDS \
  --metric-name FreeStorageSpace \
  --dimensions Name=DBInstanceIdentifier,Value=sales-analytics-prod-db \
  --start-time $(date -d '1 day ago' -u +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 3600 \
  --statistics Average
```

#### Weekly Tasks
```bash
# Update table statistics
psql "postgresql://..." -c "ANALYZE;"

# Check index usage
psql "postgresql://..." -c "
SELECT schemaname, tablename, indexname, idx_scan 
FROM pg_stat_user_indexes 
WHERE idx_scan = 0;"

# Vacuum large tables
psql "postgresql://..." -c "VACUUM ANALYZE sales_transactions;"

# Check for unused connections
psql "postgresql://..." -c "
SELECT count(*), state 
FROM pg_stat_activity 
GROUP BY state;"
```

#### Monthly Tasks
```bash
# Create new monthly partitions
psql "postgresql://..." -c "
SELECT create_monthly_partition('sales_transactions', '2024-12-01'::date);"

# Clean up old audit logs
psql "postgresql://..." -c "
DELETE FROM audit_logs 
WHERE timestamp < NOW() - INTERVAL '90 days';"

# Review and update parameter groups
aws rds describe-db-parameter-groups \
  --db-parameter-group-name sales-analytics-prod-params

# Check backup integrity
aws rds describe-db-snapshots \
  --db-instance-identifier sales-analytics-prod-db \
  --snapshot-type automated
```

### Upgrade Procedures

#### Minor Version Upgrades
```bash
# Check available versions
aws rds describe-db-engine-versions \
  --engine postgres \
  --engine-version 15.4

# Apply minor version upgrade
aws rds modify-db-instance \
  --db-instance-identifier sales-analytics-prod-db \
  --engine-version 15.5 \
  --apply-immediately
```

#### Major Version Upgrades
```bash
# 1. Create snapshot before upgrade
aws rds create-db-snapshot \
  --db-instance-identifier sales-analytics-prod-db \
  --db-snapshot-identifier pre-upgrade-snapshot

# 2. Test upgrade on staging
aws rds modify-db-instance \
  --db-instance-identifier sales-analytics-staging-db \
  --engine-version 16.1 \
  --apply-immediately

# 3. Run compatibility tests
./infrastructure/scripts/test-database.sh staging all

# 4. Apply to production during maintenance window
aws rds modify-db-instance \
  --db-instance-identifier sales-analytics-prod-db \
  --engine-version 16.1 \
  --apply-immediately false
```

---

## 📞 Support and Escalation

### Support Contacts

| Issue Type | Contact | Response Time |
|------------|---------|---------------|
| **Database Outage** | On-call DBA | 15 minutes |
| **Performance Issues** | Database Team | 1 hour |
| **Security Incidents** | Security Team | 30 minutes |
| **Backup/Recovery** | Operations Team | 2 hours |

### Escalation Procedures

1. **Level 1**: Application-level issues, basic connectivity
2. **Level 2**: Database performance, query optimization
3. **Level 3**: Infrastructure issues, AWS RDS problems
4. **Level 4**: Critical outages, data corruption

### Documentation and Resources

- **AWS RDS Documentation**: https://docs.aws.amazon.com/rds/
- **PostgreSQL Documentation**: https://www.postgresql.org/docs/
- **Internal Runbooks**: `infrastructure/docs/`
- **Monitoring Dashboards**: CloudWatch Console
- **Incident Management**: Company incident management system

---

**Document Version**: 1.0  
**Last Updated**: December 2024  
**Next Review**: January 2025  
**Owner**: Database Administration Team