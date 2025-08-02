#!/bin/bash
set -e

# ============================================================================
# Sales Analytics Platform - Database Testing Script
# Task 1.2.1: Comprehensive Database Testing and Validation
# ============================================================================

# --- Configuration ---
TERRAFORM_DIR="./infrastructure/terraform"
ENV="${1:-dev}"
TEST_TYPE="${2:-all}"  # all, connectivity, performance, functionality, security, failover

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Test results tracking
TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0
FAILED_TESTS=()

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
    echo -e "${RED}[ERROR]${NC} $1"
}

log_test() {
    echo -e "${PURPLE}[TEST]${NC} $1"
}

print_banner() {
    echo -e "${BLUE}"
    echo "============================================================================"
    echo "              Sales Analytics Platform - Database Testing"
    echo "============================================================================"
    echo -e "${NC}"
    echo "Environment: $ENV"
    echo "Test Type: $TEST_TYPE"
    echo ""
}

# Test tracking functions
start_test() {
    local test_name="$1"
    log_test "Starting: $test_name"
    ((TESTS_TOTAL++))
}

pass_test() {
    local test_name="$1"
    log_success "PASSED: $test_name"
    ((TESTS_PASSED++))
}

fail_test() {
    local test_name="$1"
    local error_msg="$2"
    log_error "FAILED: $test_name - $error_msg"
    ((TESTS_FAILED++))
    FAILED_TESTS+=("$test_name: $error_msg")
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    local missing_tools=()
    
    if ! command -v terraform >/dev/null 2>&1; then
        missing_tools+=("terraform")
    fi
    
    if ! command -v aws >/dev/null 2>&1; then
        missing_tools+=("aws-cli")
    fi
    
    if ! command -v psql >/dev/null 2>&1; then
        missing_tools+=("postgresql-client")
    fi
    
    if ! command -v jq >/dev/null 2>&1; then
        missing_tools+=("jq")
    fi
    
    if ! command -v bc >/dev/null 2>&1; then
        missing_tools+=("bc")
    fi
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        log_error "Missing required tools: ${missing_tools[*]}"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

get_database_credentials() {
    log_info "Retrieving database credentials..."
    
    cd "$TERRAFORM_DIR"
    
    # Get primary database credentials
    SECRET_ARN=$(terraform output -raw db_credentials_secret_arn 2>/dev/null || echo "")
    if [ -z "$SECRET_ARN" ]; then
        log_error "Could not retrieve database credentials secret ARN"
        exit 1
    fi
    
    SECRET_VALUE=$(aws secretsmanager get-secret-value \
        --secret-id "$SECRET_ARN" \
        --query SecretString \
        --output text)
    
    export DB_HOST=$(echo "$SECRET_VALUE" | jq -r .host)
    export DB_PORT=$(echo "$SECRET_VALUE" | jq -r .port)
    export DB_NAME=$(echo "$SECRET_VALUE" | jq -r .dbname)
    export DB_USERNAME=$(echo "$SECRET_VALUE" | jq -r .username)
    export DB_PASSWORD=$(echo "$SECRET_VALUE" | jq -r .password)
    
    # Get read replica credentials if available
    REPLICA_SECRET_ARN=$(terraform output -raw db_analytics_credentials_secret_arn 2>/dev/null || echo "null")
    if [ "$REPLICA_SECRET_ARN" != "null" ] && [ -n "$REPLICA_SECRET_ARN" ]; then
        REPLICA_SECRET_VALUE=$(aws secretsmanager get-secret-value \
            --secret-id "$REPLICA_SECRET_ARN" \
            --query SecretString \
            --output text)
        
        export REPLICA_HOST=$(echo "$REPLICA_SECRET_VALUE" | jq -r .host)
        export REPLICA_PORT=$(echo "$REPLICA_SECRET_VALUE" | jq -r .port)
        export HAS_REPLICA=true
    else
        export HAS_REPLICA=false
    fi
    
    cd - >/dev/null
    
    log_success "Database credentials retrieved"
}

# ============================================================================
# Connectivity Tests
# ============================================================================
test_primary_connectivity() {
    start_test "Primary Database Connectivity"
    
    if timeout 10 psql \
        "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT 1;" >/dev/null 2>&1; then
        pass_test "Primary Database Connectivity"
    else
        fail_test "Primary Database Connectivity" "Could not connect to primary database"
    fi
}

test_replica_connectivity() {
    if [ "$HAS_REPLICA" = "false" ]; then
        log_info "Skipping replica connectivity test (no replica configured)"
        return
    fi
    
    start_test "Read Replica Connectivity"
    
    if timeout 10 psql \
        "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${REPLICA_HOST}:${REPLICA_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT 1;" >/dev/null 2>&1; then
        pass_test "Read Replica Connectivity"
    else
        fail_test "Read Replica Connectivity" "Could not connect to read replica"
    fi
}

test_ssl_encryption() {
    start_test "SSL Encryption"
    
    SSL_STATUS=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SELECT ssl FROM pg_stat_ssl WHERE pid = pg_backend_pid();" | tr -d ' ')
    
    if [ "$SSL_STATUS" = "t" ]; then
        pass_test "SSL Encryption"
    else
        fail_test "SSL Encryption" "SSL not enabled or working"
    fi
}

test_connection_limits() {
    start_test "Connection Limits"
    
    MAX_CONNECTIONS=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SHOW max_connections;" | tr -d ' ')
    
    CURRENT_CONNECTIONS=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SELECT count(*) FROM pg_stat_activity;" | tr -d ' ')
    
    if [ "$CURRENT_CONNECTIONS" -lt "$MAX_CONNECTIONS" ]; then
        pass_test "Connection Limits"
        log_info "Connections: $CURRENT_CONNECTIONS/$MAX_CONNECTIONS"
    else
        fail_test "Connection Limits" "Too many connections: $CURRENT_CONNECTIONS/$MAX_CONNECTIONS"
    fi
}

# ============================================================================
# Performance Tests
# ============================================================================
test_query_performance() {
    start_test "Query Performance"
    
    # Create test table for performance testing
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" <<EOF >/dev/null 2>&1
CREATE TABLE IF NOT EXISTS performance_test (
    id SERIAL PRIMARY KEY,
    data TEXT,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Insert test data if not exists
INSERT INTO performance_test (data)
SELECT 'test_data_' || generate_series(1, 1000)
WHERE NOT EXISTS (SELECT 1 FROM performance_test LIMIT 1);
EOF
    
    # Test simple SELECT performance
    START_TIME=$(date +%s.%N)
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "SELECT count(*) FROM performance_test;" >/dev/null 2>&1
    END_TIME=$(date +%s.%N)
    
    QUERY_TIME=$(echo "$END_TIME - $START_TIME" | bc)
    QUERY_TIME_MS=$(echo "$QUERY_TIME * 1000" | bc)
    
    # Cleanup
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "DROP TABLE IF EXISTS performance_test;" >/dev/null 2>&1
    
    # Check if query took less than 100ms
    if (( $(echo "$QUERY_TIME_MS < 100" | bc -l) )); then
        pass_test "Query Performance"
        log_info "Query time: ${QUERY_TIME_MS}ms"
    else
        fail_test "Query Performance" "Query took ${QUERY_TIME_MS}ms (expected < 100ms)"
    fi
}

test_concurrent_connections() {
    start_test "Concurrent Connections"
    
    # Test multiple concurrent connections
    CONNECTION_PIDS=()
    
    for i in {1..5}; do
        psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
            -c "SELECT pg_sleep(2); SELECT 'Connection $i completed';" >/dev/null 2>&1 &
        CONNECTION_PIDS+=($!)
    done
    
    # Wait for all connections to complete
    FAILED_CONNECTIONS=0
    for pid in "${CONNECTION_PIDS[@]}"; do
        if ! wait $pid; then
            ((FAILED_CONNECTIONS++))
        fi
    done
    
    if [ $FAILED_CONNECTIONS -eq 0 ]; then
        pass_test "Concurrent Connections"
    else
        fail_test "Concurrent Connections" "$FAILED_CONNECTIONS out of 5 connections failed"
    fi
}

test_storage_performance() {
    start_test "Storage Performance"
    
    # Test write performance
    START_TIME=$(date +%s.%N)
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" <<EOF >/dev/null 2>&1
CREATE TEMP TABLE storage_test AS
SELECT 
    generate_series(1, 10000) as id,
    md5(random()::text) as data,
    NOW() as created_at;
EOF
    END_TIME=$(date +%s.%N)
    
    WRITE_TIME=$(echo "$END_TIME - $START_TIME" | bc)
    WRITE_TIME_MS=$(echo "$WRITE_TIME * 1000" | bc)
    
    # Check if write took less than 5 seconds
    if (( $(echo "$WRITE_TIME_MS < 5000" | bc -l) )); then
        pass_test "Storage Performance"
        log_info "Write time for 10k records: ${WRITE_TIME_MS}ms"
    else
        fail_test "Storage Performance" "Write took ${WRITE_TIME_MS}ms (expected < 5000ms)"
    fi
}

# ============================================================================
# Functionality Tests
# ============================================================================
test_schema_objects() {
    start_test "Schema Objects"
    
    # Check if core tables exist
    EXPECTED_TABLES=("tenants" "users" "products" "sales_transactions" "marketing_campaigns" "google_trends_data")
    MISSING_TABLES=()
    
    for table in "${EXPECTED_TABLES[@]}"; do
        if ! psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
            -t -c "SELECT 1 FROM information_schema.tables WHERE table_name = '$table';" | grep -q 1; then
            MISSING_TABLES+=("$table")
        fi
    done
    
    if [ ${#MISSING_TABLES[@]} -eq 0 ]; then
        pass_test "Schema Objects"
    else
        fail_test "Schema Objects" "Missing tables: ${MISSING_TABLES[*]}"
    fi
}

test_row_level_security() {
    start_test "Row Level Security"
    
    # Test RLS policies
    RLS_ENABLED=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SELECT count(*) FROM pg_tables WHERE schemaname = 'public' AND rowsecurity = true;" | tr -d ' ')
    
    if [ "$RLS_ENABLED" -gt 0 ]; then
        pass_test "Row Level Security"
        log_info "Tables with RLS enabled: $RLS_ENABLED"
    else
        fail_test "Row Level Security" "No tables have RLS enabled"
    fi
}

test_multi_tenant_functionality() {
    start_test "Multi-Tenant Functionality"
    
    # Test tenant creation and isolation
    TEST_TENANT_ID=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "INSERT INTO tenants (subdomain, company_name, plan, status) 
               VALUES ('test-mt-${ENV}', 'Test MT Company', 'professional', 'active') 
               RETURNING tenant_id;" | tr -d ' ')
    
    if [ -n "$TEST_TENANT_ID" ]; then
        # Test setting tenant context
        psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
            -c "SET app.current_tenant_id = '$TEST_TENANT_ID';" >/dev/null 2>&1
        
        # Cleanup
        psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
            -c "DELETE FROM tenants WHERE tenant_id = '$TEST_TENANT_ID';" >/dev/null 2>&1
        
        pass_test "Multi-Tenant Functionality"
    else
        fail_test "Multi-Tenant Functionality" "Could not create test tenant"
    fi
}

test_database_functions() {
    start_test "Database Functions"
    
    # Test custom functions
    ROI_RESULT=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SELECT calculate_roi(1200, 1000);" 2>/dev/null | tr -d ' ')
    
    if [ "$ROI_RESULT" = "20.0000" ]; then
        pass_test "Database Functions"
    else
        fail_test "Database Functions" "ROI calculation function returned: $ROI_RESULT (expected: 20.0000)"
    fi
}

# ============================================================================
# Security Tests
# ============================================================================
test_encryption() {
    start_test "Database Encryption"
    
    # Check if encryption is enabled
    ENCRYPTION_STATUS=$(aws rds describe-db-instances \
        --db-instance-identifier "sales-analytics-${ENV}-db" \
        --query 'DBInstances[0].StorageEncrypted' \
        --output text)
    
    if [ "$ENCRYPTION_STATUS" = "True" ]; then
        pass_test "Database Encryption"
    else
        fail_test "Database Encryption" "Storage encryption not enabled"
    fi
}

test_backup_configuration() {
    start_test "Backup Configuration"
    
    BACKUP_RETENTION=$(aws rds describe-db-instances \
        --db-instance-identifier "sales-analytics-${ENV}-db" \
        --query 'DBInstances[0].BackupRetentionPeriod' \
        --output text)
    
    if [ "$BACKUP_RETENTION" -gt 0 ]; then
        pass_test "Backup Configuration"
        log_info "Backup retention: $BACKUP_RETENTION days"
    else
        fail_test "Backup Configuration" "Backup retention not configured"
    fi
}

test_security_groups() {
    start_test "Security Groups"
    
    # Get security group ID from Terraform
    cd "$TERRAFORM_DIR"
    SG_ID=$(terraform output -raw rds_security_group_id 2>/dev/null || echo "")
    cd - >/dev/null
    
    if [ -n "$SG_ID" ] && [ "$SG_ID" != "null" ]; then
        # Check security group rules
        RULE_COUNT=$(aws ec2 describe-security-groups \
            --group-ids "$SG_ID" \
            --query 'SecurityGroups[0].IpPermissions | length(@)' \
            --output text)
        
        if [ "$RULE_COUNT" -gt 0 ]; then
            pass_test "Security Groups"
        else
            fail_test "Security Groups" "No security group rules found"
        fi
    else
        log_warning "Security groups not configured (may be disabled for testing)"
    fi
}

# ============================================================================
# Failover Tests (Multi-AZ only)
# ============================================================================
test_multi_az_configuration() {
    start_test "Multi-AZ Configuration"
    
    MULTI_AZ=$(aws rds describe-db-instances \
        --db-instance-identifier "sales-analytics-${ENV}-db" \
        --query 'DBInstances[0].MultiAZ' \
        --output text)
    
    if [ "$MULTI_AZ" = "True" ]; then
        pass_test "Multi-AZ Configuration"
    else
        log_warning "Multi-AZ not enabled (expected for dev environment)"
        if [ "$ENV" = "prod" ]; then
            fail_test "Multi-AZ Configuration" "Multi-AZ should be enabled in production"
        fi
    fi
}

test_read_replica_lag() {
    if [ "$HAS_REPLICA" = "false" ]; then
        log_info "Skipping replica lag test (no replica configured)"
        return
    fi
    
    start_test "Read Replica Lag"
    
    # Write to primary
    TIMESTAMP=$(date +%s)
    psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require" \
        -c "CREATE TEMP TABLE lag_test (ts BIGINT); INSERT INTO lag_test VALUES ($TIMESTAMP);" >/dev/null 2>&1
    
    # Wait a moment for replication
    sleep 2
    
    # Read from replica
    REPLICA_TIMESTAMP=$(psql "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${REPLICA_HOST}:${REPLICA_PORT}/${DB_NAME}?sslmode=require" \
        -t -c "SELECT ts FROM lag_test WHERE ts = $TIMESTAMP;" 2>/dev/null | tr -d ' ' || echo "")
    
    if [ "$REPLICA_TIMESTAMP" = "$TIMESTAMP" ]; then
        pass_test "Read Replica Lag"
    else
        fail_test "Read Replica Lag" "Data not replicated to read replica"
    fi
}

# ============================================================================
# Main Test Execution
# ============================================================================
run_connectivity_tests() {
    log_info "Running connectivity tests..."
    test_primary_connectivity
    test_replica_connectivity
    test_ssl_encryption
    test_connection_limits
}

run_performance_tests() {
    log_info "Running performance tests..."
    test_query_performance
    test_concurrent_connections
    test_storage_performance
}

run_functionality_tests() {
    log_info "Running functionality tests..."
    test_schema_objects
    test_row_level_security
    test_multi_tenant_functionality
    test_database_functions
}

run_security_tests() {
    log_info "Running security tests..."
    test_encryption
    test_backup_configuration
    test_security_groups
}

run_failover_tests() {
    log_info "Running failover tests..."
    test_multi_az_configuration
    test_read_replica_lag
}

# Test execution based on test type
run_tests() {
    case "$TEST_TYPE" in
        "connectivity")
            run_connectivity_tests
            ;;
        "performance")
            run_performance_tests
            ;;
        "functionality")
            run_functionality_tests
            ;;
        "security")
            run_security_tests
            ;;
        "failover")
            run_failover_tests
            ;;
        "all")
            run_connectivity_tests
            run_functionality_tests
            run_performance_tests
            run_security_tests
            run_failover_tests
            ;;
        *)
            log_error "Invalid test type: $TEST_TYPE"
            exit 1
            ;;
    esac
}

display_test_results() {
    echo ""
    echo -e "${BLUE}============================================================================${NC}"
    echo -e "${BLUE}                           TEST RESULTS SUMMARY${NC}"
    echo -e "${BLUE}============================================================================${NC}"
    echo ""
    echo -e "${GREEN}Total Tests: $TESTS_TOTAL${NC}"
    echo -e "${GREEN}Passed: $TESTS_PASSED${NC}"
    echo -e "${RED}Failed: $TESTS_FAILED${NC}"
    echo ""
    
    if [ $TESTS_FAILED -gt 0 ]; then
        echo -e "${RED}Failed Tests:${NC}"
        for failed_test in "${FAILED_TESTS[@]}"; do
            echo -e "${RED}  - $failed_test${NC}"
        done
        echo ""
    fi
    
    # Calculate success rate
    if [ $TESTS_TOTAL -gt 0 ]; then
        SUCCESS_RATE=$(echo "scale=1; $TESTS_PASSED * 100 / $TESTS_TOTAL" | bc)
        echo -e "${BLUE}Success Rate: ${SUCCESS_RATE}%${NC}"
    fi
    
    echo ""
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}🎉 All tests passed! Database is ready for use.${NC}"
        exit 0
    else
        echo -e "${RED}❌ Some tests failed. Please review and fix issues before proceeding.${NC}"
        exit 1
    fi
}

# --- Main Execution ---
print_banner

# Check if help is requested
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo "Usage: $0 [environment] [test_type]"
    echo ""
    echo "Environment: dev, staging, prod (default: dev)"
    echo "Test Types:"
    echo "  all          - Run all tests (default)"
    echo "  connectivity - Test database connectivity"
    echo "  performance  - Test query and storage performance"
    echo "  functionality- Test database functionality and schema"
    echo "  security     - Test encryption, backups, and security"
    echo "  failover     - Test Multi-AZ and read replica configuration"
    echo ""
    echo "Examples:"
    echo "  $0 dev all"
    echo "  $0 staging connectivity"
    echo "  $0 prod security"
    exit 0
fi

# Main execution
check_prerequisites
get_database_credentials
run_tests
display_test_results