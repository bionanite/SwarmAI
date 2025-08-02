#!/bin/bash

# 🧪 Stage 2: Core Backend Services - Test Runner
# Comprehensive test suite for all backend services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORTS_DIR="$TEST_DIR/reports"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT_FILE="$REPORTS_DIR/test_report_$TIMESTAMP.html"

# Create reports directory
mkdir -p "$REPORTS_DIR"

echo -e "${BLUE}🧪 Sales Analytics Platform - Stage 2 Backend Services Tests${NC}"
echo -e "${BLUE}================================================================${NC}"
echo "Test Directory: $TEST_DIR"
echo "Report File: $REPORT_FILE"
echo "Timestamp: $TIMESTAMP"
echo ""

# Function to run tests with error handling
run_test_suite() {
    local test_name="$1"
    local test_command="$2"
    local required="$3"
    
    echo -e "${YELLOW}🔄 Running $test_name...${NC}"
    echo "Command: $test_command"
    echo ""
    
    if eval "$test_command"; then
        echo -e "${GREEN}✅ $test_name PASSED${NC}"
        return 0
    else
        echo -e "${RED}❌ $test_name FAILED${NC}"
        if [ "$required" = "required" ]; then
            echo -e "${RED}💥 Critical test failed. Stopping execution.${NC}"
            exit 1
        fi
        return 1
    fi
}

# Check prerequisites
echo -e "${YELLOW}🔍 Checking Prerequisites...${NC}"
check_prerequisites() {
    local missing_deps=()
    
    if ! command -v pytest &> /dev/null; then
        missing_deps+=("pytest")
    fi
    
    if ! command -v locust &> /dev/null; then
        missing_deps+=("locust")
    fi
    
    if ! python -c "import psycopg2" 2>/dev/null; then
        missing_deps+=("psycopg2-binary")
    fi
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        echo -e "${RED}❌ Missing dependencies: ${missing_deps[*]}${NC}"
        echo "Please install missing dependencies:"
        echo "pip install pytest pytest-cov pytest-mock locust psycopg2-binary requests"
        exit 1
    fi
    
    echo -e "${GREEN}✅ All prerequisites satisfied${NC}"
}

check_prerequisites
echo ""

# Initialize test environment
echo -e "${YELLOW}🛠️ Setting up test environment...${NC}"
export PYTHONPATH="$TEST_DIR:$PYTHONPATH"
export TEST_ENVIRONMENT="true"
export DATABASE_URL="${TEST_DATABASE_URL:-postgresql://test_user:test_pass@localhost:5432/test_sales_analytics}"

# Start test execution
echo -e "${BLUE}🚀 Starting Test Execution${NC}"
echo "=============================="
echo ""

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# 1. Unit Tests
echo -e "${BLUE}📦 UNIT TESTS${NC}"
echo "=============="

run_test_suite "Tenant Management Unit Tests" \
    "pytest unit-tests/tenant-management/ -v --cov=src/tenant --cov-report=html:$REPORTS_DIR/tenant-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "User Management Unit Tests" \
    "pytest unit-tests/user-management/ -v --cov=src/user --cov-report=html:$REPORTS_DIR/user-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Product Catalog Unit Tests" \
    "pytest unit-tests/product-catalog/ -v --cov=src/catalog --cov-report=html:$REPORTS_DIR/catalog-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Sales Tracking Unit Tests" \
    "pytest unit-tests/sales-tracking/ -v --cov=src/sales --cov-report=html:$REPORTS_DIR/sales-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 2. Integration Tests
echo -e "${BLUE}🔗 INTEGRATION TESTS${NC}"
echo "==================="

run_test_suite "API Endpoints Integration Tests" \
    "pytest integration/api-endpoints/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Database Integration Tests" \
    "pytest integration/database/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Services Integration Tests" \
    "pytest integration/services/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 3. Security Tests
echo -e "${BLUE}🔒 SECURITY TESTS${NC}"
echo "================="

run_test_suite "Authentication Security Tests" \
    "pytest security/authentication/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Authorization Security Tests" \
    "pytest security/authorization/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Tenant Isolation Security Tests" \
    "pytest security/tenant-isolation/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Data Validation Security Tests" \
    "pytest security/data-validation/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 4. Performance Tests
echo -e "${BLUE}⚡ PERFORMANCE TESTS${NC}"
echo "==================="

run_test_suite "API Load Tests" \
    "cd performance/api-load-tests && python -m pytest test_api_performance.py -v" \
    "optional"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Database Performance Tests" \
    "pytest performance/database-performance/ -v" \
    "optional"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Concurrent Users Tests" \
    "pytest performance/concurrent-users/ -v" \
    "optional"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 5. End-to-End Tests
echo -e "${BLUE}🚀 END-TO-END TESTS${NC}"
echo "==================="

run_test_suite "Tenant Lifecycle E2E Tests" \
    "pytest e2e-tests/tenant-lifecycle/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "User Workflows E2E Tests" \
    "pytest e2e-tests/user-workflows/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Sales Workflows E2E Tests" \
    "pytest e2e-tests/sales-workflows/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# Generate Test Summary Report
echo -e "${BLUE}📊 TEST SUMMARY${NC}"
echo "================"
echo "Total Tests: $TOTAL_TESTS"
echo -e "Passed: ${GREEN}$PASSED_TESTS${NC}"
echo -e "Failed: ${RED}$FAILED_TESTS${NC}"
echo "Success Rate: $(( PASSED_TESTS * 100 / TOTAL_TESTS ))%"
echo ""

# Generate HTML Report
cat > "$REPORT_FILE" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>Stage 2 Backend Services Test Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #f0f0f0; padding: 20px; border-radius: 5px; }
        .summary { background: #e7f3ff; padding: 15px; margin: 20px 0; border-radius: 5px; }
        .pass { color: #28a745; }
        .fail { color: #dc3545; }
        .test-section { margin: 20px 0; }
        table { width: 100%; border-collapse: collapse; margin: 10px 0; }
        th, td { padding: 8px; border: 1px solid #ddd; text-align: left; }
        th { background-color: #f2f2f2; }
    </style>
</head>
<body>
    <div class="header">
        <h1>🧪 Stage 2: Core Backend Services Test Report</h1>
        <p><strong>Generated:</strong> $(date)</p>
        <p><strong>Test Environment:</strong> ${ENVIRONMENT:-development}</p>
    </div>
    
    <div class="summary">
        <h2>📊 Test Summary</h2>
        <table>
            <tr><th>Metric</th><th>Value</th></tr>
            <tr><td>Total Tests</td><td>$TOTAL_TESTS</td></tr>
            <tr><td>Passed</td><td class="pass">$PASSED_TESTS</td></tr>
            <tr><td>Failed</td><td class="fail">$FAILED_TESTS</td></tr>
            <tr><td>Success Rate</td><td>$(( PASSED_TESTS * 100 / TOTAL_TESTS ))%</td></tr>
        </table>
    </div>
    
    <div class="test-section">
        <h2>🎯 Test Categories</h2>
        <ul>
            <li><strong>Unit Tests:</strong> Backend service components (95% coverage target)</li>
            <li><strong>Integration Tests:</strong> API endpoints and service communication</li>
            <li><strong>Security Tests:</strong> Authentication, authorization, and tenant isolation</li>
            <li><strong>Performance Tests:</strong> Load testing and response time validation</li>
            <li><strong>End-to-End Tests:</strong> Complete workflow testing</li>
        </ul>
    </div>
    
    <div class="test-section">
        <h2>📋 Coverage Reports</h2>
        <ul>
            <li><a href="tenant-coverage/index.html">Tenant Management Coverage</a></li>
            <li><a href="user-coverage/index.html">User Management Coverage</a></li>
            <li><a href="catalog-coverage/index.html">Product Catalog Coverage</a></li>
            <li><a href="sales-coverage/index.html">Sales Tracking Coverage</a></li>
        </ul>
    </div>
</body>
</html>
EOF

echo -e "${GREEN}📄 Test report generated: $REPORT_FILE${NC}"

# Final status
if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "${GREEN}🎉 All tests passed successfully!${NC}"
    exit 0
else
    echo -e "${RED}💥 Some tests failed. Please check the reports.${NC}"
    exit 1
fi