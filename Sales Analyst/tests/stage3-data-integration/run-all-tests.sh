#!/bin/bash

# 🧪 Stage 3: Data Integration Layer - Test Runner
# Comprehensive test suite for all data integration services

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

echo -e "${BLUE}🧪 Sales Analytics Platform - Stage 3 Data Integration Tests${NC}"
echo -e "${BLUE}================================================================${NC}"
echo "Test Directory: $TEST_DIR"
echo "Report File: $REPORT_FILE"
echo "Timestamp: $TIMESTAMP"
echo ""

# Test environment setup
export PYTHONPATH="$TEST_DIR:$PYTHONPATH"
export TEST_ENVIRONMENT="true"
export MOCK_EXTERNAL_APIS="true"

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

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

echo -e "${BLUE}🚀 Starting Data Integration Tests${NC}"
echo "====================================="
echo ""

# 1. Unit Tests
echo -e "${BLUE}📦 UNIT TESTS${NC}"
echo "=============="

run_test_suite "Amazon Integration Unit Tests" \
    "pytest unit-tests/amazon-integration/ -v --cov=src/integrations/amazon --cov-report=html:$REPORTS_DIR/amazon-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "eBay Integration Unit Tests" \
    "pytest unit-tests/ebay-integration/ -v --cov=src/integrations/ebay --cov-report=html:$REPORTS_DIR/ebay-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Google Ads Integration Unit Tests" \
    "pytest unit-tests/google-ads-integration/ -v --cov=src/integrations/google_ads --cov-report=html:$REPORTS_DIR/google-ads-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Data Reconciliation Unit Tests" \
    "pytest unit-tests/data-reconciliation/ -v --cov=src/reconciliation --cov-report=html:$REPORTS_DIR/reconciliation-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 2. Integration Tests
echo -e "${BLUE}🔗 INTEGRATION TESTS${NC}"
echo "==================="

run_test_suite "API Connectivity Tests" \
    "pytest integration/api-connectivity/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Data Synchronization Tests" \
    "pytest integration/data-sync/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Error Handling Tests" \
    "pytest integration/error-handling/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 3. Performance Tests
echo -e "${BLUE}⚡ PERFORMANCE TESTS${NC}"
echo "==================="

run_test_suite "Data Ingestion Performance" \
    "pytest performance/data-ingestion/ -v" \
    "optional"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "Sync Performance Tests" \
    "pytest performance/sync-performance/ -v" \
    "optional"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 4. End-to-End Tests
echo -e "${BLUE}🚀 END-TO-END TESTS${NC}"
echo "==================="

run_test_suite "Full Sync Workflows" \
    "pytest e2e-tests/full-sync-workflows/ -v" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# Generate Test Summary
echo -e "${BLUE}📊 TEST SUMMARY${NC}"
echo "================"
echo "Total Tests: $TOTAL_TESTS"
echo -e "Passed: ${GREEN}$PASSED_TESTS${NC}"
echo -e "Failed: ${RED}$FAILED_TESTS${NC}"
echo "Success Rate: $(( PASSED_TESTS * 100 / TOTAL_TESTS ))%"

# Final status
if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "${GREEN}🎉 All data integration tests passed!${NC}"
    exit 0
else
    echo -e "${RED}💥 Some tests failed. Check the reports.${NC}"
    exit 1
fi