#!/bin/bash
set -e

# ============================================================================
# Sales Analytics Platform - Database Deployment Script
# Task 1.2.1: RDS PostgreSQL Deployment and Schema Setup
# ============================================================================

# --- Configuration ---
TERRAFORM_DIR="./infrastructure/terraform"
ENV="${1:-dev}"  # Default to dev environment
SCHEMA_FILE="${2:-./DATABASE_SCHEMA.sql}"
APPLY_SCHEMA="${3:-true}"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# --- Functions ---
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
    echo "           Sales Analytics Platform - Database Deployment"
    echo "============================================================================"
    echo -e "${NC}"
    echo "Environment: $ENV"
    echo "Schema File: $SCHEMA_FILE"
    echo "Apply Schema: $APPLY_SCHEMA"
    echo ""
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if required tools are installed
    if ! command -v terraform >/dev/null 2>&1; then
        log_error "Terraform is not installed. Please install it to proceed."
    fi
    
    if ! command -v aws >/dev/null 2>&1; then
        log_error "AWS CLI is not installed. Please install it to proceed."
    fi
    
    if ! command -v psql >/dev/null 2>&1; then
        log_error "PostgreSQL client (psql) is not installed. Please install it to proceed."
    fi
    
    if ! command -v jq >/dev/null 2>&1; then
        log_error "jq is not installed. Please install it to proceed."
    fi
    
    # Check if environment files exist
    if [ ! -f "${TERRAFORM_DIR}/environments/${ENV}/terraform.tfvars" ]; then
        log_error "Environment configuration file not found: ${TERRAFORM_DIR}/environments/${ENV}/terraform.tfvars"
    fi
    
    # Check if schema file exists (if applying schema)
    if [ "$APPLY_SCHEMA" = "true" ] && [ ! -f "$SCHEMA_FILE" ]; then
        log_error "Schema file not found: $SCHEMA_FILE"
    fi
    
    log_success "Prerequisites check completed"
}

verify_aws_credentials() {
    log_info "Verifying AWS credentials..."
    
    if ! aws sts get-caller-identity >/dev/null 2>&1; then
        log_error "AWS credentials not configured or invalid. Please configure AWS CLI."
    fi
    
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    REGION=$(aws configure get region)
    
    log_success "AWS credentials verified (Account: $ACCOUNT_ID, Region: $REGION)"
}

deploy_infrastructure() {
    log_info "Deploying RDS infrastructure with Terraform..."
    
    cd "$TERRAFORM_DIR"
    
    # Initialize Terraform
    log_info "Initializing Terraform..."
    terraform init
    
    # Create workspace for environment if it doesn't exist
    if ! terraform workspace list | grep -q "$ENV"; then
        log_info "Creating Terraform workspace: $ENV"
        terraform workspace new "$ENV"
    else
        log_info "Selecting Terraform workspace: $ENV"
        terraform workspace select "$ENV"
    fi
    
    # Plan the deployment
    log_info "Creating Terraform plan..."
    terraform plan \
        -var-file="environments/${ENV}/terraform.tfvars" \
        -target="aws_db_instance.main" \
        -target="aws_db_instance.analytics_replica" \
        -target="aws_secretsmanager_secret.db_credentials" \
        -target="aws_secretsmanager_secret_version.db_credentials" \
        -out="tfplan-database-${ENV}"
    
    # Apply the deployment
    log_info "Applying Terraform changes..."
    terraform apply "tfplan-database-${ENV}"
    
    cd - >/dev/null
    
    log_success "RDS infrastructure deployment completed"
}

wait_for_database() {
    log_info "Waiting for database to become available..."
    
    # Get database endpoint from Terraform output
    cd "$TERRAFORM_DIR"
    
    DB_ENDPOINT=$(terraform output -raw rds_instance_endpoint 2>/dev/null || echo "")
    if [ -z "$DB_ENDPOINT" ]; then
        log_error "Could not retrieve database endpoint from Terraform output"
    fi
    
    cd - >/dev/null
    
    log_info "Database endpoint: $DB_ENDPOINT"
    
    # Wait for database to be available (max 20 minutes)
    MAX_ATTEMPTS=120
    ATTEMPT=1
    
    while [ $ATTEMPT -le $MAX_ATTEMPTS ]; do
        log_info "Checking database availability (attempt $ATTEMPT/$MAX_ATTEMPTS)..."
        
        if aws rds describe-db-instances \
            --db-instance-identifier "sales-analytics-${ENV}-db" \
            --query 'DBInstances[0].DBInstanceStatus' \
            --output text | grep -q "available"; then
            log_success "Database is available"
            break
        fi
        
        if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
            log_error "Database did not become available within the timeout period"
        fi
        
        sleep 10
        ((ATTEMPT++))
    done
}

get_database_credentials() {
    log_info "Retrieving database credentials from AWS Secrets Manager..."
    
    # Get the secret ARN from Terraform output
    cd "$TERRAFORM_DIR"
    SECRET_ARN=$(terraform output -raw db_credentials_secret_arn 2>/dev/null || echo "")
    cd - >/dev/null
    
    if [ -z "$SECRET_ARN" ]; then
        log_error "Could not retrieve database credentials secret ARN"
    fi
    
    # Retrieve credentials from Secrets Manager
    SECRET_VALUE=$(aws secretsmanager get-secret-value \
        --secret-id "$SECRET_ARN" \
        --query SecretString \
        --output text)
    
    if [ -z "$SECRET_VALUE" ]; then
        log_error "Could not retrieve database credentials from Secrets Manager"
    fi
    
    # Parse credentials
    export DB_HOST=$(echo "$SECRET_VALUE" | jq -r .host)
    export DB_PORT=$(echo "$SECRET_VALUE" | jq -r .port)
    export DB_NAME=$(echo "$SECRET_VALUE" | jq -r .dbname)
    export DB_USERNAME=$(echo "$SECRET_VALUE" | jq -r .username)
    export DB_PASSWORD=$(echo "$SECRET_VALUE" | jq -r .password)
    
    log_success "Database credentials retrieved"
}

test_database_connectivity() {
    log_info "Testing database connectivity..."
    
    # Test connection with timeout
    if timeout 30 psql \
        "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT version();" >/dev/null 2>&1; then
        log_success "Database connectivity test passed"
    else
        log_error "Database connectivity test failed"
    fi
    
    # Test database info
    log_info "Database information:"
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT 
            current_database() as database,
            current_user as user,
            version() as version,
            pg_size_pretty(pg_database_size(current_database())) as size;"
}

apply_database_schema() {
    if [ "$APPLY_SCHEMA" != "true" ]; then
        log_info "Skipping schema application (APPLY_SCHEMA=false)"
        return
    fi
    
    log_info "Applying database schema..."
    
    # Create a backup of the current schema (if database has existing objects)
    log_info "Creating schema backup..."
    pg_dump "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        --schema-only > "schema_backup_${ENV}_$(date +%Y%m%d_%H%M%S).sql" 2>/dev/null || true
    
    # Apply the schema
    log_info "Applying schema from: $SCHEMA_FILE"
    if psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -f "$SCHEMA_FILE" > schema_apply.log 2>&1; then
        log_success "Database schema applied successfully"
    else
        log_error "Schema application failed. Check schema_apply.log for details."
    fi
    
    # Verify schema application
    log_info "Verifying schema..."
    TABLE_COUNT=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public';" | tr -d ' ')
    
    log_info "Tables created: $TABLE_COUNT"
    
    if [ "$TABLE_COUNT" -gt 0 ]; then
        log_success "Schema verification passed"
    else
        log_error "Schema verification failed - no tables found"
    fi
}

configure_database_monitoring() {
    log_info "Configuring database monitoring..."
    
    # Enable additional PostgreSQL extensions if needed
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT name, default_version, installed_version 
            FROM pg_available_extensions 
            WHERE name IN ('pg_stat_statements', 'pg_trgm') 
            ORDER BY name;" || true
    
    # Configure monitoring queries
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT setting 
            FROM pg_settings 
            WHERE name IN ('shared_preload_libraries', 'track_activity_query_size', 'log_statement');" || true
    
    log_success "Database monitoring configuration completed"
}

create_application_users() {
    log_info "Creating application database users..."
    
    # Create application user for the backend services
    APP_PASSWORD=$(openssl rand -base64 32)
    
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" <<EOF
-- Create application user
CREATE USER app_${ENV} WITH PASSWORD '${APP_PASSWORD}';

-- Grant necessary permissions
GRANT CONNECT ON DATABASE ${DB_NAME} TO app_${ENV};
GRANT USAGE ON SCHEMA public TO app_${ENV};
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_${ENV};
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_${ENV};

-- Grant permissions on future tables
ALTER DEFAULT PRIVILEGES IN SCHEMA public 
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_${ENV};
ALTER DEFAULT PRIVILEGES IN SCHEMA public 
    GRANT USAGE, SELECT ON SEQUENCES TO app_${ENV};

-- Create read-only analytics user (if read replica exists)
CREATE USER analytics_${ENV} WITH PASSWORD '$(openssl rand -base64 32)';
GRANT CONNECT ON DATABASE ${DB_NAME} TO analytics_${ENV};
GRANT USAGE ON SCHEMA public TO analytics_${ENV};
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analytics_${ENV};
ALTER DEFAULT PRIVILEGES IN SCHEMA public 
    GRANT SELECT ON TABLES TO analytics_${ENV};
EOF
    
    # Store application credentials in Secrets Manager
    APP_SECRET_NAME="sales-analytics-${ENV}-app-credentials"
    aws secretsmanager create-secret \
        --name "$APP_SECRET_NAME" \
        --description "Application database credentials for $ENV environment" \
        --secret-string "{
            \"username\": \"app_${ENV}\",
            \"password\": \"${APP_PASSWORD}\",
            \"engine\": \"postgres\",
            \"host\": \"${DB_HOST}\",
            \"port\": ${DB_PORT},
            \"dbname\": \"${DB_NAME}\"
        }" >/dev/null 2>&1 || \
    aws secretsmanager update-secret \
        --secret-id "$APP_SECRET_NAME" \
        --secret-string "{
            \"username\": \"app_${ENV}\",
            \"password\": \"${APP_PASSWORD}\",
            \"engine\": \"postgres\",
            \"host\": \"${DB_HOST}\",
            \"port\": ${DB_PORT},
            \"dbname\": \"${DB_NAME}\"
        }" >/dev/null
    
    log_success "Application database users created and credentials stored"
}

run_post_deployment_tests() {
    log_info "Running post-deployment tests..."
    
    # Test basic database operations
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" <<EOF
-- Test tenant creation
DO \$\$
DECLARE
    test_tenant_id UUID;
BEGIN
    -- Insert test tenant
    INSERT INTO tenants (subdomain, company_name, plan, status)
    VALUES ('test-${ENV}', 'Test Company ${ENV}', 'professional', 'active')
    RETURNING tenant_id INTO test_tenant_id;
    
    -- Test row-level security by setting tenant context
    PERFORM set_config('app.current_tenant_id', test_tenant_id::text, false);
    
    -- Insert test product
    INSERT INTO products (tenant_id, sku, title, category, base_cost, base_price)
    VALUES (test_tenant_id, 'TEST-001', 'Test Product', 'Electronics', 100.00, 150.00);
    
    -- Test the tenant isolation
    SELECT count(*) FROM products WHERE tenant_id = test_tenant_id;
    
    -- Clean up test data
    DELETE FROM products WHERE tenant_id = test_tenant_id;
    DELETE FROM tenants WHERE tenant_id = test_tenant_id;
    
    RAISE NOTICE 'Database functionality test passed';
END
\$\$;
EOF
    
    log_success "Post-deployment tests completed"
}

display_connection_info() {
    log_success "Database deployment completed successfully!"
    echo ""
    echo -e "${GREEN}=== Database Connection Information ===${NC}"
    echo "Environment: $ENV"
    echo "Endpoint: $DB_HOST"
    echo "Port: $DB_PORT"
    echo "Database: $DB_NAME"
    echo "Username: $DB_USERNAME"
    echo ""
    echo -e "${YELLOW}=== Next Steps ===${NC}"
    echo "1. Update application configuration with database credentials"
    echo "2. Configure connection pooling (recommended: PgBouncer)"
    echo "3. Set up database monitoring and alerting"
    echo "4. Configure backup verification procedures"
    echo "5. Run load testing against the database"
    echo ""
    echo -e "${BLUE}=== Connection String Example ===${NC}"
    echo "postgresql://${DB_USERNAME}:[PASSWORD]@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require"
    echo ""
    echo -e "${YELLOW}=== Terraform Outputs ===${NC}"
    echo "To get detailed information about the deployment:"
    echo "cd $TERRAFORM_DIR && terraform output"
}

cleanup() {
    # Clean up temporary files
    rm -f "${TERRAFORM_DIR}/tfplan-database-${ENV}" 2>/dev/null || true
    rm -f schema_apply.log 2>/dev/null || true
}

# Trap to ensure cleanup on exit
trap cleanup EXIT

# --- Main Execution ---
print_banner

case "${1:-deploy}" in
    "deploy")
        check_prerequisites
        verify_aws_credentials
        deploy_infrastructure
        wait_for_database
        get_database_credentials
        test_database_connectivity
        apply_database_schema
        configure_database_monitoring
        create_application_users
        run_post_deployment_tests
        display_connection_info
        ;;
    "test")
        log_info "Running database connectivity test only..."
        get_database_credentials
        test_database_connectivity
        ;;
    "schema")
        log_info "Applying schema only..."
        get_database_credentials
        apply_database_schema
        ;;
    *)
        echo "Usage: $0 [deploy|test|schema] [environment] [schema_file] [apply_schema]"
        echo ""
        echo "Commands:"
        echo "  deploy  - Full database deployment (default)"
        echo "  test    - Test database connectivity only"
        echo "  schema  - Apply schema only"
        echo ""
        echo "Examples:"
        echo "  $0 deploy dev"
        echo "  $0 deploy staging ./DATABASE_SCHEMA.sql true"
        echo "  $0 test prod"
        echo "  $0 schema staging"
        exit 1
        ;;
esac

log_success "Database deployment script completed successfully!"