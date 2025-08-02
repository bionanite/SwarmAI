# Sales Analytics Platform - Database Migration System

## Overview

This directory contains the complete database migration system for the Sales Analytics Platform, implementing a multi-tenant PostgreSQL schema with Row-Level Security (RLS), advanced analytics capabilities, and comprehensive migration management using Flyway.

## 🏗️ Architecture

### Multi-Tenant Design
- **Row-Level Security (RLS)**: Complete tenant data isolation at the database level
- **Shared Schema**: Single database serving multiple tenants efficiently  
- **Performance Optimized**: Tenant-aware indexes and partitioning strategies
- **Scalable**: Support for 1,000+ concurrent tenants

### Schema Structure
- **7 Migration Files**: Modular schema deployment
- **50+ Tables**: Complete sales analytics data model
- **30+ Indexes**: Optimized for multi-tenant queries
- **24 Partitions**: Monthly partitioning for sales transactions
- **25+ RLS Policies**: Comprehensive tenant isolation

## 📁 Directory Structure

```
infrastructure/database/
├── flyway.conf                    # Flyway configuration template
├── sql/                          # Migration files
│   ├── V1__Initial_Schema.sql    # Core tables and types
│   ├── V2__Sales_And_Transactions.sql  # Sales data with partitioning
│   ├── V3__Marketing_And_Analytics.sql # Marketing and ROI analytics
│   ├── V4__AI_ML_And_Forecasting.sql  # ML models and forecasting
│   ├── V5__Row_Level_Security.sql     # RLS policies and security
│   ├── V6__Functions_And_Views.sql    # Functions and materialized views
│   └── V7__Initial_Data_And_Indexes.sql # Performance indexes and demo data
├── scripts/
│   ├── flyway-migrate.sh         # Migration deployment script
│   ├── flyway-rollback.sh        # Manual rollback procedures
│   └── validate-schema.sh        # Schema validation and testing
├── backups/                      # Backup storage directory
└── README.md                     # This documentation
```

## 🚀 Quick Start

### Prerequisites

1. **Flyway CLI** (version 8.0+)
   ```bash
   # Download from https://flywaydb.org/download/
   # Or install via package manager
   brew install flyway  # macOS
   ```

2. **PostgreSQL Client Tools**
   ```bash
   # Ubuntu/Debian
   sudo apt-get install postgresql-client
   
   # macOS
   brew install postgresql
   ```

3. **AWS CLI** (for credentials and RDS access)
   ```bash
   pip install awscli
   aws configure
   ```

### Deploy Schema

1. **Run Migration**
   ```bash
   cd infrastructure/database/scripts
   ./flyway-migrate.sh dev migrate
   ```

2. **Validate Deployment**
   ```bash
   ./validate-schema.sh dev all
   ```

## 📋 Migration Files

### V1: Initial Schema (Core Foundation)
- **Enums**: Tenant status, user roles, platform types
- **Core Tables**: Tenants, users, products, inventory
- **Multi-tenancy**: Foreign key relationships with cascade delete
- **Constraints**: Business rule validation and data integrity

### V2: Sales and Transactions (Partitioned Performance)
- **Sales Transactions**: Main transaction table with monthly partitioning
- **Customer Analytics**: Aggregated customer metrics and segmentation
- **Performance**: 24 monthly partitions (2024-2025) for optimal query performance
- **Indexes**: Multi-tenant aware indexes for fast data retrieval

### V3: Marketing and Analytics (ROI Engine)
- **Marketing Campaigns**: Multi-platform campaign management
- **Performance Metrics**: Daily aggregated marketing performance data
- **Google Trends**: Market intelligence and trend analysis
- **ROI Analytics**: Pre-computed ROI calculations for dashboards

### V4: AI/ML and Forecasting (Advanced Analytics)
- **ML Models**: Model registry with versioning and performance tracking
- **Demand Forecasts**: AI-generated predictions with confidence intervals
- **Feature Store**: Comprehensive feature engineering for ML
- **Data Integration**: External API connections and sync management

### V5: Row Level Security (Multi-Tenant Isolation)
- **RLS Policies**: 25+ policies for complete tenant data isolation
- **Application Roles**: Service accounts with appropriate permissions
- **Security Functions**: Tenant context management and validation
- **Super Admin**: Emergency access bypass for system administration

### V6: Functions and Views (Performance Optimization)
- **Business Functions**: ROI calculation, LTV analysis, partition management
- **Materialized Views**: Pre-computed aggregations for dashboard performance
- **Audit Logging**: Comprehensive audit trail for compliance
- **Maintenance**: Automated partition creation and view refresh

### V7: Initial Data and Indexes (Production Ready)
- **Performance Indexes**: 30+ optimized indexes for multi-tenant queries
- **Demo Data**: Development environment sample data
- **Analytics Functions**: View refresh and performance analysis
- **Final Optimization**: Statistics update and performance tuning

## 🔧 Usage Examples

### Environment Deployment

```bash
# Development environment
./flyway-migrate.sh dev migrate

# Staging environment  
./flyway-migrate.sh staging migrate

# Production environment
./flyway-migrate.sh prod migrate
```

### Schema Validation

```bash
# Full validation
./validate-schema.sh dev all

# Security-only validation
./validate-schema.sh prod security

# Performance testing
./validate-schema.sh staging performance
```

### Rollback Operations

```bash
# Rollback one version
./flyway-rollback.sh dev

# Rollback to specific version
./flyway-rollback.sh prod 5

# Emergency rollback with confirmation skip
./flyway-rollback.sh staging 3 true
```

### Migration Information

```bash
# Check migration status
./flyway-migrate.sh dev info

# Validate current state
./flyway-migrate.sh prod validate

# Repair schema history
./flyway-migrate.sh dev repair
```

## 🛡️ Security Features

### Row-Level Security (RLS)
- **Tenant Isolation**: Complete data separation at database level
- **Policy Enforcement**: Automatic tenant filtering on all queries
- **Role-Based Access**: Granular permissions for different user types
- **Context Management**: Secure tenant context setting and validation

### Access Control
- **Service Accounts**: Dedicated roles for application and analytics
- **Minimal Permissions**: Principle of least privilege enforcement
- **Audit Trail**: Complete logging of all database operations
- **Emergency Access**: Super admin bypass for critical operations

## ⚡ Performance Features

### Partitioning Strategy
- **Monthly Partitions**: Sales transactions partitioned by transaction_date
- **Automatic Creation**: Future partitions created automatically
- **Query Optimization**: Partition pruning for improved performance
- **Maintenance**: Automated partition management functions

### Indexing Strategy
- **Multi-Tenant Indexes**: Tenant ID as leading column for optimal filtering
- **Composite Indexes**: Multi-column indexes for complex queries
- **Partial Indexes**: Filtered indexes for active/relevant data only
- **Full-Text Search**: GIN indexes for product and keyword searching

### Materialized Views
- **Dashboard Performance**: Pre-computed KPIs and metrics
- **Refresh Strategy**: Automated refresh during off-peak hours
- **Tenant-Specific**: Isolated materialized data per tenant
- **Incremental Updates**: Efficient refresh procedures

## 🔍 Monitoring and Maintenance

### Health Checks
```sql
-- Check RLS policy status
SELECT schemaname, tablename, rowsecurity 
FROM pg_tables 
WHERE rowsecurity = true;

-- Monitor partition usage
SELECT schemaname, tablename, pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename))
FROM pg_tables 
WHERE tablename LIKE 'sales_transactions_y%'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- Validate tenant isolation
SELECT set_tenant_context('your-tenant-id'::UUID);
SELECT COUNT(*) FROM products;  -- Should only see tenant's products
```

### Performance Analysis
```sql
-- Analyze database performance
SELECT * FROM analyze_database_performance();

-- Check query performance
SELECT query, mean_time, calls 
FROM pg_stat_statements 
WHERE query LIKE '%tenant_id%'
ORDER BY mean_time DESC;

-- Monitor materialized view freshness
SELECT oid::regclass, last_refresh 
FROM pg_stat_user_tables 
WHERE relname LIKE '%summary%';
```

### Maintenance Tasks
```sql
-- Create future partitions
SELECT create_quarterly_partitions();

-- Refresh analytics views
SELECT refresh_analytics_views();

-- Update table statistics
ANALYZE;

-- Check constraint violations
SELECT COUNT(*) FROM audit_logs WHERE success = false;
```

## 🚨 Troubleshooting

### Common Issues

1. **Migration Failures**
   ```bash
   # Check migration status
   ./flyway-migrate.sh dev info
   
   # Repair schema history if needed
   ./flyway-migrate.sh dev repair
   
   # Validate and re-run
   ./flyway-migrate.sh dev validate
   ./flyway-migrate.sh dev migrate
   ```

2. **RLS Policy Issues**
   ```sql
   -- Check current tenant context
   SELECT current_setting('app.current_tenant_id', true);
   
   -- Clear and reset context
   SELECT clear_tenant_context();
   SELECT set_tenant_context('valid-tenant-id'::UUID);
   ```

3. **Performance Issues**
   ```sql
   -- Check for missing indexes
   SELECT * FROM pg_stat_user_tables WHERE idx_scan = 0;
   
   -- Analyze table statistics
   ANALYZE;
   
   -- Check partition pruning
   EXPLAIN (ANALYZE, BUFFERS) 
   SELECT * FROM sales_transactions 
   WHERE tenant_id = 'tenant-id' AND transaction_date >= '2024-01-01';
   ```

### Recovery Procedures

1. **Backup Recovery**
   ```bash
   # List available backups
   ls -la infrastructure/database/backups/
   
   # Restore from backup
   gunzip backup-file.sql.gz
   psql -h host -U user -d database < backup-file.sql
   ```

2. **Rollback Procedures**
   ```bash
   # Create backup before rollback
   ./flyway-rollback.sh env target_version
   
   # Verify rollback success
   ./validate-schema.sh env structure
   ```

## 📚 References

- [Flyway Documentation](https://flywaydb.org/documentation/)
- [PostgreSQL Row Level Security](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)
- [PostgreSQL Partitioning](https://www.postgresql.org/docs/current/ddl-partitioning.html)
- [Multi-Tenant Database Design Patterns](https://docs.microsoft.com/en-us/azure/sql-database/saas-tenancy-app-design-patterns)

## 🎯 Task Completion Status

### ✅ Task 1.2.2: Schema Implementation
- [x] Apply complete schema from DATABASE_SCHEMA.sql
- [x] Implement all Row-Level Security policies  
- [x] Create performance indexes and partitions
- [x] Schema validation and query performance testing
- [x] Complete schema design documentation

### ✅ Task 1.2.3: Migration System Setup
- [x] Implement Flyway migration tool configuration
- [x] Create rollback procedures for all migrations
- [x] Set up schema versioning system
- [x] Migration and rollback testing procedures
- [x] Complete migration process documentation

**Status**: ✅ **COMPLETED** - Production-ready database migration system with comprehensive multi-tenant schema, RLS policies, performance optimization, and automated migration management.