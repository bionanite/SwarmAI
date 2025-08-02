#!/bin/bash
set -e

# ============================================================================
# Sales Analytics Platform - Flyway Migration Script
# Task 1.2.3: Migration System Setup
# ============================================================================

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATABASE_DIR="$(dirname "$SCRIPT_DIR")"
ENV="${1:-dev}"
OPERATION="${2:-migrate}"  # migrate, validate, info, repair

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
    echo -e "${BLUE}"
    echo "============================================================================"
    echo "           Sales Analytics Platform - Database Migration"
    echo "============================================================================"
    echo -e "${NC}"
    echo "Environment: $ENV"
    echo "Operation: $OPERATION"
    echo "Database Directory: $DATABASE_DIR"
    echo ""
}

# Load environment configuration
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

# Validate prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if Flyway is installed
    if ! command -v flyway >/dev/null 2>&1; then
        log_error "Flyway is not installed. Please install Flyway CLI to proceed."
    fi
    
    # Check if AWS CLI is available (for credentials)
    if ! command -v aws >/dev/null 2>&1; then
        log_warning "AWS CLI not found. Manual credential input may be required."
    fi
    
    # Check if jq is available (for JSON parsing)
    if ! command -v jq >/dev/null 2>&1; then
        log_warning "jq not found. Some automatic configuration may not work."
    fi
    
    # Check if PostgreSQL client is available
    if ! command -v psql >/dev/null 2>&1; then
        log_warning "PostgreSQL client not found. Connection testing will be limited."
    fi
    
    log_success "Prerequisites check completed"
}

# Test database connectivity
test_database_connection() {
    log_info "Testing database connectivity..."
    
    # Create temporary connection test
    if command -v psql >/dev/null 2>&1; then
        if PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" -c "SELECT 1;" >/dev/null 2>&1; then
            log_success "Database connection successful"
        else
            log_error "Failed to connect to database. Please check credentials and network connectivity."
        fi
    else
        log_warning "PostgreSQL client not available. Skipping connection test."
    fi
}

# Setup Flyway configuration
setup_flyway_config() {
    log_info "Setting up Flyway configuration..."
    
    # Create temporary Flyway configuration
    cat > "${DATABASE_DIR}/flyway-temp.conf" <<EOF
# Temporary Flyway configuration for ${ENV} environment
flyway.url=jdbc:postgresql://${DB_HOST}:${DB_PORT}/${DB_NAME}
flyway.user=${DB_USERNAME}
flyway.password=${DB_PASSWORD}

# Migration settings
flyway.locations=filesystem:${DATABASE_DIR}/sql
flyway.sqlMigrationPrefix=V
flyway.sqlMigrationSeparator=__
flyway.sqlMigrationSuffixes=.sql
flyway.encoding=UTF-8
flyway.table=flyway_schema_history

# Validation settings
flyway.validateOnMigrate=true
flyway.cleanOnValidationError=false
flyway.cleanDisabled=true

# Performance settings
flyway.connectRetries=10
flyway.connectRetriesInterval=60

# Schema settings
flyway.defaultSchema=public
flyway.schemas=public

# Placeholder configuration
flyway.placeholderReplacement=true
flyway.placeholders.environment=${ENV}
flyway.placeholders.project_name=sales_analytics

# Output settings
flyway.outputQueryResults=true

# Baseline settings (for existing databases)
flyway.baselineOnMigrate=false
flyway.baselineVersion=1
flyway.baselineDescription=Initial baseline

# Logging
flyway.loggers=console
EOF
    
    log_success "Flyway configuration created"
}

# Execute Flyway operation
execute_flyway_operation() {
    log_info "Executing Flyway operation: $OPERATION"
    
    cd "$DATABASE_DIR"
    
    case "$OPERATION" in
        "migrate")
            log_info "Running database migrations..."
            flyway -configFiles=flyway-temp.conf migrate
            log_success "Database migration completed successfully"
            ;;
        "validate")
            log_info "Validating database schema..."
            flyway -configFiles=flyway-temp.conf validate
            log_success "Database schema validation completed"
            ;;
        "info")
            log_info "Getting migration information..."
            flyway -configFiles=flyway-temp.conf info
            ;;
        "repair")
            log_info "Repairing schema history..."
            flyway -configFiles=flyway-temp.conf repair
            log_success "Schema history repair completed"
            ;;
        "baseline")
            log_info "Setting baseline version..."
            flyway -configFiles=flyway-temp.conf baseline
            log_success "Database baseline set"
            ;;
        *)
            log_error "Unknown operation: $OPERATION. Supported operations: migrate, validate, info, repair, baseline"
            ;;
    esac
}

# Post-migration tasks
post_migration_tasks() {
    if [ "$OPERATION" = "migrate" ]; then
        log_info "Running post-migration tasks..."
        
        # Create quarterly partitions
        if command -v psql >/dev/null 2>&1; then
            PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" \
                -c "SELECT create_quarterly_partitions();" >/dev/null 2>&1 || log_warning "Could not create quarterly partitions"
            
            # Refresh materialized views
            PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" \
                -c "SELECT refresh_analytics_views();" >/dev/null 2>&1 || log_warning "Could not refresh materialized views"
        fi
        
        log_success "Post-migration tasks completed"
    fi
}

# Cleanup temporary files
cleanup() {
    log_info "Cleaning up temporary files..."
    
    if [ -f "${DATABASE_DIR}/flyway-temp.conf" ]; then
        rm -f "${DATABASE_DIR}/flyway-temp.conf"
    fi
    
    log_success "Cleanup completed"
}

# Generate migration report
generate_report() {
    if [ "$OPERATION" = "migrate" ]; then
        log_info "Generating migration report..."
        
        REPORT_FILE="${DATABASE_DIR}/migration-report-${ENV}-$(date +%Y%m%d-%H%M%S).txt"
        
        cat > "$REPORT_FILE" <<EOF
Sales Analytics Platform - Database Migration Report
====================================================
Environment: $ENV
Date: $(date)
Database Host: $DB_HOST
Database Name: $DB_NAME
Operation: $OPERATION

Migration Status: SUCCESS
EOF
        
        if command -v flyway >/dev/null 2>&1; then
            echo "" >> "$REPORT_FILE"
            echo "Schema History:" >> "$REPORT_FILE"
            flyway -configFiles="${DATABASE_DIR}/flyway-temp.conf" info >> "$REPORT_FILE" 2>/dev/null || echo "Could not retrieve schema history" >> "$REPORT_FILE"
        fi
        
        log_success "Migration report generated: $REPORT_FILE"
    fi
}

# Main execution function
main() {
    print_banner
    
    # Trap for cleanup on exit
    trap cleanup EXIT
    
    check_prerequisites
    load_environment_config
    test_database_connection
    setup_flyway_config
    execute_flyway_operation
    post_migration_tasks
    generate_report
    
    log_success "Database migration operation completed successfully!"
    
    if [ "$OPERATION" = "migrate" ]; then
        echo ""
        log_info "Next steps:"
        echo "1. Verify application connectivity"
        echo "2. Run application tests"
        echo "3. Monitor database performance"
        echo "4. Set up regular maintenance tasks"
    fi
}

# Show usage information
show_usage() {
    echo "Usage: $0 [environment] [operation]"
    echo ""
    echo "Arguments:"
    echo "  environment    Target environment (dev, staging, prod) [default: dev]"
    echo "  operation      Flyway operation (migrate, validate, info, repair, baseline) [default: migrate]"
    echo ""
    echo "Examples:"
    echo "  $0 dev migrate          # Run migrations in dev environment"
    echo "  $0 prod validate        # Validate schema in production"
    echo "  $0 staging info         # Show migration info for staging"
    echo ""
}

# Handle command line arguments
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    show_usage
    exit 0
fi

# Execute main function
main "$@"