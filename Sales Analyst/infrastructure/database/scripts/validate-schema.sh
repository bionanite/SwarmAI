#!/bin/bash
set -e

# ============================================================================
# Sales Analytics Platform - Schema Validation Script
# Task 1.2.2: Schema Implementation - Validation and Testing
# ============================================================================

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATABASE_DIR="$(dirname "$SCRIPT_DIR")"
ENV="${1:-dev}"
TEST_TYPE="${2:-all}"  # all, structure, data, performance, security

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test counters
TESTS_PASSED=0
TESTS_FAILED=0
TOTAL_TESTS=0

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
    TESTS_PASSED=$((TESTS_PASSED + 1))
}

log_error() {
    echo -e "${RED}[FAILED]${NC} $1"
    TESTS_FAILED=$((TESTS_FAILED + 1))
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_banner() {
    echo -e "${BLUE}"
    echo "============================================================================"
    echo "           Sales Analytics Platform - Schema Validation"
    echo "============================================================================"
    echo -e "${NC}"
    echo "Environment: $ENV"
    echo "Test Type: $TEST_TYPE"
    echo ""
}

# Load database configuration
load_database_config() {
    source "${SCRIPT_DIR}/flyway-migrate.sh"
    load_environment_config
}

# Run SQL test and check result
run_sql_test() {
    local test_name="$1"
    local sql_query="$2"
    local expected_result="$3"
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    
    local result=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" \
        -t -c "$sql_query" 2>/dev/null | tr -d ' \n' || echo "ERROR")
    
    if [ "$result" = "$expected_result" ]; then
        log_success "$test_name"
    else
        log_error "$test_name (Expected: $expected_result, Got: $result)"
    fi
}

# Test database structure
test_structure() {
    log_info "Testing database structure..."
    
    # Test that all major tables exist
    run_sql_test "Tenants table exists" \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'tenants';" \
        "1"
    
    run_sql_test "Users table exists" \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'users';" \
        "1"
    
    run_sql_test "Products table exists" \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'products';" \
        "1"
    
    run_sql_test "Sales transactions table exists" \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'sales_transactions';" \
        "1"
    
    run_sql_test "Marketing campaigns table exists" \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'marketing_campaigns';" \
        "1"
    
    # Test that partitions exist
    run_sql_test "Sales transaction partitions exist" \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name LIKE 'sales_transactions_y%';" \
        "24"
    
    # Test that required extensions are installed
    run_sql_test "UUID extension installed" \
        "SELECT COUNT(*) FROM pg_extension WHERE extname = 'uuid-ossp';" \
        "1"
    
    run_sql_test "Trigram extension installed" \
        "SELECT COUNT(*) FROM pg_extension WHERE extname = 'pg_trgm';" \
        "1"
    
    # Test that custom types exist
    run_sql_test "Tenant status enum exists" \
        "SELECT COUNT(*) FROM pg_type WHERE typname = 'tenant_status';" \
        "1"
    
    run_sql_test "User role enum exists" \
        "SELECT COUNT(*) FROM pg_type WHERE typname = 'user_role';" \
        "1"
}

# Test Row Level Security
test_security() {
    log_info "Testing Row Level Security policies..."
    
    # Test that RLS is enabled on key tables
    run_sql_test "RLS enabled on tenants table" \
        "SELECT COUNT(*) FROM pg_class WHERE relname = 'tenants' AND relrowsecurity = true;" \
        "1"
    
    run_sql_test "RLS enabled on users table" \
        "SELECT COUNT(*) FROM pg_class WHERE relname = 'users' AND relrowsecurity = true;" \
        "1"
    
    run_sql_test "RLS enabled on products table" \
        "SELECT COUNT(*) FROM pg_class WHERE relname = 'products' AND relrowsecurity = true;" \
        "1"
    
    run_sql_test "RLS enabled on sales_transactions table" \
        "SELECT COUNT(*) FROM pg_class WHERE relname = 'sales_transactions' AND relrowsecurity = true;" \
        "1"
    
    # Test that RLS policies exist
    run_sql_test "Tenant isolation policies exist" \
        "SELECT COUNT(*) FROM pg_policy WHERE polname LIKE '%tenant%isolation%';" \
        "10"
    
    # Test security functions exist
    run_sql_test "Set tenant context function exists" \
        "SELECT COUNT(*) FROM pg_proc WHERE proname = 'set_tenant_context';" \
        "1"
    
    run_sql_test "Get current tenant function exists" \
        "SELECT COUNT(*) FROM pg_proc WHERE proname = 'get_current_tenant_id';" \
        "1"
}

# Test performance features
test_performance() {
    log_info "Testing performance features..."
    
    # Test that critical indexes exist
    run_sql_test "Tenant-based indexes exist" \
        "SELECT COUNT(*) FROM pg_indexes WHERE indexname LIKE '%tenant%';" \
        "30"
    
    run_sql_test "Sales transaction date index exists" \
        "SELECT COUNT(*) FROM pg_indexes WHERE indexname = 'idx_sales_tenant_date';" \
        "1"
    
    run_sql_test "Product SKU index exists" \
        "SELECT COUNT(*) FROM pg_indexes WHERE indexname = 'idx_products_tenant_sku';" \
        "1"
    
    # Test materialized views exist
    run_sql_test "Daily sales summary view exists" \
        "SELECT COUNT(*) FROM pg_matviews WHERE matviewname = 'daily_sales_summary';" \
        "1"
    
    run_sql_test "Tenant KPI summary view exists" \
        "SELECT COUNT(*) FROM pg_matviews WHERE matviewname = 'tenant_kpi_summary';" \
        "1"
    
    # Test that performance functions exist
    run_sql_test "ROI calculation function exists" \
        "SELECT COUNT(*) FROM pg_proc WHERE proname = 'calculate_roi';" \
        "1"
    
    run_sql_test "Partition creation function exists" \
        "SELECT COUNT(*) FROM pg_proc WHERE proname = 'create_monthly_partition';" \
        "1"
}

# Test data integrity
test_data_integrity() {
    log_info "Testing data integrity..."
    
    # Test foreign key constraints
    run_sql_test "Foreign key constraints exist" \
        "SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_type = 'FOREIGN KEY';" \
        "15"
    
    # Test check constraints
    run_sql_test "Check constraints exist" \
        "SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_type = 'CHECK';" \
        "8"
    
    # Test unique constraints
    run_sql_test "Unique constraints exist" \
        "SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_type = 'UNIQUE';" \
        "25"
    
    # Test that demo data exists (if in dev environment)
    if [ "$ENV" = "dev" ]; then
        run_sql_test "Demo tenant exists" \
            "SELECT COUNT(*) FROM tenants WHERE subdomain = 'demo';" \
            "1"
        
        run_sql_test "Demo admin user exists" \
            "SELECT COUNT(*) FROM users WHERE email = 'admin@demo.salesanalytics.com';" \
            "1"
    fi
}

# Test multi-tenant isolation
test_multi_tenant_isolation() {
    log_info "Testing multi-tenant data isolation..."
    
    # Create test tenant context and verify isolation
    local isolation_test_sql="
    DO \$\$
    DECLARE
        tenant1_id UUID := uuid_generate_v4();
        tenant2_id UUID := uuid_generate_v4();
        test_result INTEGER;
    BEGIN
        -- Insert test tenants
        INSERT INTO tenants (tenant_id, subdomain, company_name) VALUES 
            (tenant1_id, 'test1', 'Test Company 1'),
            (tenant2_id, 'test2', 'Test Company 2');
        
        -- Set tenant context and verify isolation
        PERFORM set_tenant_context(tenant1_id);
        
        -- This should only see tenant1 data
        SELECT COUNT(*) INTO test_result FROM tenants;
        
        IF test_result = 1 THEN
            RAISE NOTICE 'ISOLATION_TEST_PASSED';
        ELSE
            RAISE NOTICE 'ISOLATION_TEST_FAILED: Expected 1, got %', test_result;
        END IF;
        
        -- Cleanup
        PERFORM clear_tenant_context();
        DELETE FROM tenants WHERE tenant_id IN (tenant1_id, tenant2_id);
    END \$\$;
    "
    
    local isolation_result=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" \
        -c "$isolation_test_sql" 2>&1 | grep "ISOLATION_TEST" || echo "ISOLATION_TEST_ERROR")
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if echo "$isolation_result" | grep -q "PASSED"; then
        log_success "Multi-tenant isolation test"
    else
        log_error "Multi-tenant isolation test"
    fi
}

# Performance benchmarking
test_query_performance() {
    log_info "Testing query performance..."
    
    # Test that key queries run within performance thresholds
    local perf_test_sql="
    DO \$\$
    DECLARE
        start_time TIMESTAMP;
        end_time TIMESTAMP;
        duration INTERVAL;
        duration_ms INTEGER;
    BEGIN
        -- Test tenant-filtered product query
        start_time := clock_timestamp();
        PERFORM * FROM products WHERE tenant_id = (SELECT tenant_id FROM tenants LIMIT 1) LIMIT 100;
        end_time := clock_timestamp();
        duration := end_time - start_time;
        duration_ms := EXTRACT(milliseconds FROM duration);
        
        IF duration_ms < 100 THEN
            RAISE NOTICE 'PERFORMANCE_TEST_PASSED: Product query took % ms', duration_ms;
        ELSE
            RAISE NOTICE 'PERFORMANCE_TEST_FAILED: Product query took % ms (expected < 100ms)', duration_ms;
        END IF;
    END \$\$;
    "
    
    local perf_result=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USERNAME" -d "$DB_NAME" \
        -c "$perf_test_sql" 2>&1 | grep "PERFORMANCE_TEST" || echo "PERFORMANCE_TEST_ERROR")
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if echo "$perf_result" | grep -q "PASSED"; then
        log_success "Query performance test"
    else
        log_error "Query performance test"
    fi
}

# Generate validation report
generate_validation_report() {
    log_info "Generating validation report..."
    
    local report_file="${DATABASE_DIR}/validation-report-${ENV}-$(date +%Y%m%d-%H%M%S).txt"
    local success_rate=$(echo "scale=2; $TESTS_PASSED * 100 / $TOTAL_TESTS" | bc)
    
    cat > "$report_file" <<EOF
Sales Analytics Platform - Schema Validation Report
===================================================
Environment: $ENV
Test Type: $TEST_TYPE
Date: $(date)
Database Host: $DB_HOST
Database Name: $DB_NAME

Test Results:
- Total Tests: $TOTAL_TESTS
- Tests Passed: $TESTS_PASSED
- Tests Failed: $TESTS_FAILED
- Success Rate: ${success_rate}%

Test Status: $(if [ $TESTS_FAILED -eq 0 ]; then echo "PASSED"; else echo "FAILED"; fi)

Test Categories:
- Database Structure: $(if [ "$TEST_TYPE" = "all" ] || [ "$TEST_TYPE" = "structure" ]; then echo "TESTED"; else echo "SKIPPED"; fi)
- Row Level Security: $(if [ "$TEST_TYPE" = "all" ] || [ "$TEST_TYPE" = "security" ]; then echo "TESTED"; else echo "SKIPPED"; fi)
- Performance Features: $(if [ "$TEST_TYPE" = "all" ] || [ "$TEST_TYPE" = "performance" ]; then echo "TESTED"; else echo "SKIPPED"; fi)
- Data Integrity: $(if [ "$TEST_TYPE" = "all" ] || [ "$TEST_TYPE" = "data" ]; then echo "TESTED"; else echo "SKIPPED"; fi)
- Multi-tenant Isolation: $(if [ "$TEST_TYPE" = "all" ] || [ "$TEST_TYPE" = "security" ]; then echo "TESTED"; else echo "SKIPPED"; fi)

EOF
    
    log_success "Validation report generated: $report_file"
}

# Main execution function
main() {
    print_banner
    
    # Validate prerequisites
    if ! command -v psql >/dev/null 2>&1; then
        log_error "PostgreSQL client (psql) is required for validation"
        exit 1
    fi
    
    if ! command -v bc >/dev/null 2>&1; then
        log_warning "bc calculator not found. Some calculations may not work."
    fi
    
    load_database_config
    
    # Run tests based on test type
    case "$TEST_TYPE" in
        "all")
            test_structure
            test_security
            test_performance
            test_data_integrity
            test_multi_tenant_isolation
            test_query_performance
            ;;
        "structure")
            test_structure
            ;;
        "security")
            test_security
            test_multi_tenant_isolation
            ;;
        "performance")
            test_performance
            test_query_performance
            ;;
        "data")
            test_data_integrity
            ;;
        *)
            log_error "Unknown test type: $TEST_TYPE. Supported types: all, structure, security, performance, data"
            exit 1
            ;;
    esac
    
    generate_validation_report
    
    # Print summary
    echo ""
    echo "============================================================================"
    if [ $TESTS_FAILED -eq 0 ]; then
        log_success "All tests passed! Schema validation completed successfully."
        echo "✅ Database schema is properly implemented and ready for use."
    else
        log_error "Some tests failed. Please review the issues and fix them."
        echo "❌ Database schema validation failed. Check the report for details."
        exit 1
    fi
    echo "============================================================================"
}

# Show usage information
show_usage() {
    echo "Usage: $0 [environment] [test_type]"
    echo ""
    echo "Arguments:"
    echo "  environment    Target environment (dev, staging, prod) [default: dev]"
    echo "  test_type      Type of tests to run (all, structure, security, performance, data) [default: all]"
    echo ""
    echo "Examples:"
    echo "  $0 dev all              # Run all validation tests in dev"
    echo "  $0 prod security        # Run security tests in production"
    echo "  $0 staging performance  # Run performance tests in staging"
    echo ""
}

# Handle command line arguments
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    show_usage
    exit 0
fi

# Execute main function
main "$@"