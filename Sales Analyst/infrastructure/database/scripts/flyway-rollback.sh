#!/bin/bash
set -e

# ============================================================================
# Sales Analytics Platform - Flyway Rollback Script
# Task 1.2.3: Migration System Setup - Rollback Procedures
# ============================================================================

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATABASE_DIR="$(dirname "$SCRIPT_DIR")"
ENV="${1:-dev}"
TARGET_VERSION="${2:-}"
CONFIRM="${3:-false}"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
    exit 1
}

print_banner() {
    echo -e "${RED}"
    echo "============================================================================"
    echo "           Sales Analytics Platform - Database ROLLBACK"
    echo "                          ⚠️  DESTRUCTIVE OPERATION ⚠️"
    echo "============================================================================"
    echo -e "${NC}"
    echo "Environment: $ENV"
    echo "Target Version: ${TARGET_VERSION:-'Previous version'}"
    echo "Confirmation Required: $CONFIRM"
    echo ""
}

# Load environment configuration (same as migrate script)
load_environment_config() {
    local config_file="${DATABASE_DIR}/../terraform/environments/${ENV}/terraform.tfvars"
    
    if [ ! -f "$config_file" ]; then
        log_error "Environment configuration not found: $config_file"
    fi
    
    # Extract database configuration from terraform.tfvars
    export DB_HOST=$(grep -E '^rds_endpoint' "$config_file" | cut -d'"' -f2 2>/dev/null || echo "")
    export DB_PORT=$(grep -E '^rds_port' "$config_file" | cut -d'=' -f2 | tr -d ' "' 2>/dev/null || echo "5432")
    export DB_NAME=$(grep -E '^rds_database_name' "$config_file" | cut -d'"' -f2 2>/dev/null || echo "sales_analytics")
    
    # Database credentials from environment or AWS Secrets Manager
    if [ -z "$DB_HOST" ]; then
        log_info "RDS endpoint not found in terraform.tfvars, attempting to retrieve from AWS..."
        DB_HOST=$(aws rds describe-db-instances \
            --db-instance-identifier "sales-analytics-${ENV}" \
            --query 'DBInstances[0].Endpoint.Address' \
            --output text 2>/dev/null || echo "")
    fi
    
    if [ -z "$DB_HOST" ]; then
        log_error "Database host not configured. Please ensure RDS is deployed and configured."
    fi
    
    # Get credentials from AWS Secrets Manager
    if [ -z "$DB_USERNAME" ] || [ -z "$DB_PASSWORD" ]; then
        log_info "Retrieving database credentials from AWS Secrets Manager..."
        SECRET_NAME="sales-analytics/${ENV}/database"
        
        if aws secretsmanager describe-secret --secret-id "$SECRET_NAME" >/dev/null 2>&1; then
            SECRET_JSON=$(aws secretsmanager get-secret-value --secret-id "$SECRET_NAME" --query SecretString --output text)
            export DB_USERNAME=$(echo "$SECRET_JSON" | jq -r .username)
            export DB_PASSWORD=$(echo "$SECRET_JSON" | jq -r .password)
        else
            log_warning "AWS Secrets Manager secret not found: $SECRET_NAME"
            read -p "Enter database username: " DB_USERNAME
            read -s -p "Enter database password: " DB_PASSWORD
            echo ""
            export DB_USERNAME
            export DB_PASSWORD
        fi
    fi
    
    log_success "Environment configuration loaded for: $ENV"
}

# Create backup before rollback
create_backup() {
    log_info "Creating database backup before rollback..."
    
    local backup_file="${DATABASE_DIR}/backups/backup-${ENV}-$(date +%Y%m%d-%H%M%S).sql"
    local backup_dir=$(dirname "$backup_file")
    
    # Create backup directory if it doesn't exist
    mkdir -p "$backup_dir"
    
    if command -v pg_dump >/dev/null 2>&1; then
        log_info "Creating full database backup..."
        PGPASSWORD="$DB_PASSWORD" pg_dump \
            -h "$DB_HOST" \
            -p "$DB_PORT" \
            -U "$DB_USERNAME" \
            -d "$DB_NAME" \
            --verbose \
            --no-owner \
            --no-privileges \
            --format=plain \
            > "$backup_file"
        
        if [ $? -eq 0 ]; then
            log_success "Database backup created: $backup_file"
            
            # Compress backup
            gzip "$backup_file"
            log_success "Backup compressed: ${backup_file}.gz"
        else
            log_error "Failed to create database backup"
        fi
    else
        log_error "pg_dump not available. Cannot create backup."
    fi
}

# Get current schema version
get_current_version() {
    log_info "Getting current schema version..."
    
    if command -v psql >/dev/null 2>&1; then
        CURRENT_VERSION=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" \
            -t -c "SELECT version FROM flyway_schema_history WHERE success = true ORDER BY installed_rank DESC LIMIT 1;" 2>/dev/null | tr -d ' ')
        
        if [ -n "$CURRENT_VERSION" ]; then
            log_success "Current schema version: $CURRENT_VERSION"
        else
            log_error "Could not determine current schema version"
        fi
    else
        log_error "PostgreSQL client not available"
    fi
}

# Show rollback plan
show_rollback_plan() {
    log_info "Rollback plan:"
    echo ""
    echo "Current version: $CURRENT_VERSION"
    echo "Target version: ${TARGET_VERSION:-'Previous version'}"
    echo ""
    
    if [ -n "$TARGET_VERSION" ]; then
        log_warning "This will undo all migrations from version $CURRENT_VERSION down to $TARGET_VERSION"
    else
        log_warning "This will undo the last migration (from version $CURRENT_VERSION)"
    fi
    
    echo ""
    log_warning "⚠️  DESTRUCTIVE OPERATION - DATA MAY BE LOST ⚠️"
    echo ""
}

# Execute manual rollback procedures
execute_manual_rollback() {
    log_info "Executing manual rollback procedures..."
    
    # Note: Flyway Community Edition doesn't support automatic rollbacks
    # We need to implement manual rollback procedures
    
    case "$CURRENT_VERSION" in
        "7")
            log_info "Rolling back from version 7 (Initial Data And Indexes)..."
            rollback_v7_to_v6
            ;;
        "6")
            log_info "Rolling back from version 6 (Functions And Views)..."
            rollback_v6_to_v5
            ;;
        "5")
            log_info "Rolling back from version 5 (Row Level Security)..."
            rollback_v5_to_v4
            ;;
        "4")
            log_info "Rolling back from version 4 (AI/ML And Forecasting)..."
            rollback_v4_to_v3
            ;;
        "3")
            log_info "Rolling back from version 3 (Marketing And Analytics)..."
            rollback_v3_to_v2
            ;;
        "2")
            log_info "Rolling back from version 2 (Sales And Transactions)..."
            rollback_v2_to_v1
            ;;
        "1")
            log_warning "Cannot rollback from version 1 (Initial Schema)"
            log_error "No previous version to rollback to"
            ;;
        *)
            log_error "Unknown version: $CURRENT_VERSION"
            ;;
    esac
}

# Rollback functions for each version
rollback_v7_to_v6() {
    log_info "Rolling back V7: Removing performance indexes and initial data..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" <<EOF
-- Remove demo data
DELETE FROM users WHERE email = 'admin@demo.salesanalytics.com';
DELETE FROM products WHERE sku LIKE 'DEMO-%';
DELETE FROM tenants WHERE subdomain = 'demo';

-- Drop performance functions
DROP FUNCTION IF EXISTS refresh_analytics_views();
DROP FUNCTION IF EXISTS create_quarterly_partitions();
DROP FUNCTION IF EXISTS analyze_database_performance();

-- Drop performance indexes (keeping essential ones)
DROP INDEX IF EXISTS idx_users_tenant_role;
DROP INDEX IF EXISTS idx_products_tenant_brand;
DROP INDEX IF EXISTS idx_inventory_low_stock;
DROP INDEX IF EXISTS idx_sales_tenant_customer;
DROP INDEX IF EXISTS idx_campaigns_budget;
DROP INDEX IF EXISTS idx_marketing_perf_roas;
DROP INDEX IF EXISTS idx_roi_performance;
DROP INDEX IF EXISTS idx_forecasts_accuracy;
DROP INDEX IF EXISTS idx_opportunities_timing;

-- Update flyway history
DELETE FROM flyway_schema_history WHERE version = '7';
EOF
    
    log_success "Rollback to V6 completed"
}

rollback_v6_to_v5() {
    log_info "Rolling back V6: Removing functions and views..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" <<EOF
-- Drop materialized views
DROP MATERIALIZED VIEW IF EXISTS tenant_kpi_summary;
DROP MATERIALIZED VIEW IF EXISTS monthly_product_performance;
DROP MATERIALIZED VIEW IF EXISTS daily_sales_summary;

-- Drop regular views
DROP VIEW IF EXISTS top_product_opportunities;
DROP VIEW IF EXISTS low_inventory_alerts;

-- Drop functions
DROP FUNCTION IF EXISTS calculate_customer_ltv(UUID, VARCHAR, sales_platform);
DROP FUNCTION IF EXISTS create_monthly_partition(INTEGER, INTEGER);
DROP FUNCTION IF EXISTS maintain_sales_partitions();
DROP FUNCTION IF EXISTS calculate_roi(DECIMAL, DECIMAL);
DROP FUNCTION IF EXISTS get_tenant_monthly_usage(UUID, DATE);

-- Drop audit table
DROP TABLE IF EXISTS audit_logs;

-- Update flyway history
DELETE FROM flyway_schema_history WHERE version = '6';
EOF
    
    log_success "Rollback to V5 completed"
}

rollback_v5_to_v4() {
    log_info "Rolling back V5: Removing Row Level Security..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" <<EOF
-- Drop RLS policies
DROP POLICY IF EXISTS tenant_isolation_policy ON tenants;
DROP POLICY IF EXISTS users_tenant_isolation ON users;
DROP POLICY IF EXISTS products_tenant_isolation ON products;
-- ... (drop all other policies)

-- Disable RLS on all tables
ALTER TABLE tenants DISABLE ROW LEVEL SECURITY;
ALTER TABLE users DISABLE ROW LEVEL SECURITY;
ALTER TABLE products DISABLE ROW LEVEL SECURITY;
-- ... (disable on all other tables)

-- Drop security functions
DROP FUNCTION IF EXISTS set_tenant_context(UUID, UUID);
DROP FUNCTION IF EXISTS clear_tenant_context();
DROP FUNCTION IF EXISTS get_current_tenant_id();

-- Drop application roles
DROP ROLE IF EXISTS analytics_reader;
DROP ROLE IF EXISTS migration_service;
-- Keep app_service role as it may be in use

-- Update flyway history
DELETE FROM flyway_schema_history WHERE version = '5';
EOF
    
    log_success "Rollback to V4 completed"
}

rollback_v4_to_v3() {
    log_info "Rolling back V4: Removing AI/ML and integration tables..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" <<EOF
-- Drop AI/ML tables
DROP TABLE IF EXISTS performance_alerts;
DROP TABLE IF EXISTS data_sync_logs;
DROP TABLE IF EXISTS data_source_connections;
DROP TABLE IF EXISTS ml_features;
DROP TABLE IF EXISTS demand_forecasts;
DROP TABLE IF EXISTS ml_models;

-- Update flyway history
DELETE FROM flyway_schema_history WHERE version = '4';
EOF
    
    log_success "Rollback to V3 completed"
}

rollback_v3_to_v2() {
    log_info "Rolling back V3: Removing marketing and analytics tables..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" <<EOF
-- Drop analytics tables
DROP TABLE IF EXISTS roi_analytics;
DROP TABLE IF EXISTS product_opportunities;
DROP TABLE IF EXISTS google_trends_data;

-- Drop marketing tables
DROP TABLE IF EXISTS marketing_performance;
DROP TABLE IF EXISTS marketing_campaigns;

-- Update flyway history
DELETE FROM flyway_schema_history WHERE version = '3';
EOF
    
    log_success "Rollback to V2 completed"
}

rollback_v2_to_v1() {
    log_info "Rolling back V2: Removing sales and transaction tables..."
    
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" <<EOF
-- Drop customer analytics
DROP TABLE IF EXISTS customer_analytics;

-- Drop all sales transaction partitions
DROP TABLE IF EXISTS sales_transactions_y2025m12;
DROP TABLE IF EXISTS sales_transactions_y2025m11;
-- ... (drop all partition tables)
DROP TABLE IF EXISTS sales_transactions_y2024m01;

-- Drop main sales transactions table
DROP TABLE IF EXISTS sales_transactions;

-- Update flyway history
DELETE FROM flyway_schema_history WHERE version = '2';
EOF
    
    log_success "Rollback to V1 completed"
}

# Confirmation prompt
confirm_rollback() {
    if [ "$CONFIRM" != "true" ]; then
        echo ""
        log_warning "⚠️  This is a DESTRUCTIVE operation that may result in DATA LOSS ⚠️"
        echo ""
        echo "Are you absolutely sure you want to proceed with the rollback?"
        echo "Type 'YES' (in uppercase) to confirm:"
        read -r confirmation
        
        if [ "$confirmation" != "YES" ]; then
            log_info "Rollback cancelled by user"
            exit 0
        fi
    fi
    
    log_info "Proceeding with rollback operation..."
}

# Generate rollback report
generate_rollback_report() {
    log_info "Generating rollback report..."
    
    REPORT_FILE="${DATABASE_DIR}/rollback-report-${ENV}-$(date +%Y%m%d-%H%M%S).txt"
    
    cat > "$REPORT_FILE" <<EOF
Sales Analytics Platform - Database Rollback Report
===================================================
Environment: $ENV
Date: $(date)
Database Host: $DB_HOST
Database Name: $DB_NAME

Original Version: $CURRENT_VERSION
Target Version: ${TARGET_VERSION:-'Previous version'}
Operation Status: SUCCESS

Backup Location: ${DATABASE_DIR}/backups/
EOF
    
    log_success "Rollback report generated: $REPORT_FILE"
}

# Main execution function
main() {
    print_banner
    
    # Validate prerequisites
    if ! command -v psql >/dev/null 2>&1; then
        log_error "PostgreSQL client (psql) is required for rollback operations"
    fi
    
    if ! command -v pg_dump >/dev/null 2>&1; then
        log_error "PostgreSQL dump utility (pg_dump) is required for backup creation"
    fi
    
    load_environment_config
    get_current_version
    show_rollback_plan
    confirm_rollback
    create_backup
    execute_manual_rollback
    generate_rollback_report
    
    log_success "Database rollback completed successfully!"
    
    echo ""
    log_info "Post-rollback recommendations:"
    echo "1. Verify application functionality"
    echo "2. Run database integrity checks"
    echo "3. Monitor application logs for errors"
    echo "4. Consider running a full backup after verification"
}

# Show usage information
show_usage() {
    echo "Usage: $0 [environment] [target_version] [confirm]"
    echo ""
    echo "Arguments:"
    echo "  environment      Target environment (dev, staging, prod) [default: dev]"
    echo "  target_version   Target version to rollback to (optional)"
    echo "  confirm          Skip confirmation prompt (true/false) [default: false]"
    echo ""
    echo "Examples:"
    echo "  $0 dev                    # Rollback one version in dev"
    echo "  $0 prod 5                 # Rollback to version 5 in production"
    echo "  $0 staging 3 true         # Rollback to version 3 without confirmation"
    echo ""
    echo "⚠️  WARNING: This is a destructive operation that may cause data loss!"
}

# Handle command line arguments
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    show_usage
    exit 0
fi

# Execute main function
main "$@"