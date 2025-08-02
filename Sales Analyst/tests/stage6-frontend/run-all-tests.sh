#!/bin/bash

# 🧪 Stage 6: Frontend Development - Test Runner
# Comprehensive test suite for React/Next.js frontend application

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRONTEND_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../sales-analytics-frontend" && pwd)"
REPORTS_DIR="$TEST_DIR/reports"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# Create reports directory
mkdir -p "$REPORTS_DIR"

echo -e "${BLUE}🧪 Sales Analytics Platform - Stage 6 Frontend Tests${NC}"
echo -e "${BLUE}================================================================${NC}"
echo "Test Directory: $TEST_DIR"
echo "Frontend Directory: $FRONTEND_DIR"
echo "Reports Directory: $REPORTS_DIR"
echo "Timestamp: $TIMESTAMP"
echo ""

# Function to run tests with error handling
run_test_suite() {
    local test_name="$1"
    local test_command="$2"
    local required="$3"
    local working_dir="$4"
    
    echo -e "${YELLOW}🔄 Running $test_name...${NC}"
    echo "Command: $test_command"
    echo "Working Directory: ${working_dir:-$FRONTEND_DIR}"
    echo ""
    
    if [ -n "$working_dir" ]; then
        cd "$working_dir"
    else
        cd "$FRONTEND_DIR"
    fi
    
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

# Check if we're in the frontend directory
if [ ! -f "$FRONTEND_DIR/package.json" ]; then
    echo -e "${RED}❌ Frontend package.json not found. Please ensure the frontend is set up.${NC}"
    exit 1
fi

# Navigate to frontend directory
cd "$FRONTEND_DIR"

# Install dependencies if needed
if [ ! -d "node_modules" ]; then
    echo -e "${YELLOW}📦 Installing frontend dependencies...${NC}"
    npm ci
fi

echo -e "${BLUE}🚀 Starting Frontend Tests${NC}"
echo "=============================="
echo ""

# 1. Linting and Code Quality
echo -e "${BLUE}🔍 CODE QUALITY${NC}"
echo "==============="

run_test_suite "ESLint Code Quality" \
    "npm run lint" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

run_test_suite "TypeScript Type Checking" \
    "npm run type-check" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 2. Unit Tests
echo -e "${BLUE}🧪 UNIT TESTS${NC}"
echo "=============="

run_test_suite "React Component Unit Tests" \
    "npm run test:unit -- --coverage --watchAll=false --passWithNoTests" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 3. Build Tests
echo -e "${BLUE}🏗️ BUILD TESTS${NC}"
echo "==============="

run_test_suite "Next.js Production Build" \
    "npm run build" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

echo ""

# 4. Bundle Analysis (if available)
echo -e "${BLUE}📊 BUNDLE ANALYSIS${NC}"
echo "=================="

if command -v npx &> /dev/null && npm list --depth=0 webpack-bundle-analyzer &> /dev/null; then
    run_test_suite "Bundle Size Analysis" \
        "npm run analyze -- --no-open" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
else
    echo -e "${YELLOW}⚠️ Bundle analyzer not available, skipping bundle analysis${NC}"
fi

echo ""

# 5. Accessibility Tests (if axe-core is available)
echo -e "${BLUE}♿ ACCESSIBILITY TESTS${NC}"
echo "====================="

if npm list --depth=0 @axe-core/react &> /dev/null; then
    run_test_suite "Accessibility Compliance Tests" \
        "npm run test:a11y -- --passWithNoTests" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
else
    echo -e "${YELLOW}⚠️ Accessibility testing tools not available, skipping a11y tests${NC}"
fi

echo ""

# 6. E2E Tests (if Cypress or Playwright is available)
echo -e "${BLUE}🚀 END-TO-END TESTS${NC}"
echo "==================="

if npm list --depth=0 cypress &> /dev/null; then
    run_test_suite "Cypress E2E Tests" \
        "npm run test:e2e:headless -- --spec 'cypress/e2e/**/*.cy.{js,jsx,ts,tsx}'" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
elif npm list --depth=0 @playwright/test &> /dev/null; then
    run_test_suite "Playwright E2E Tests" \
        "npm run test:e2e:playwright" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
else
    echo -e "${YELLOW}⚠️ E2E testing tools not available, skipping E2E tests${NC}"
fi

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
cat > "$REPORTS_DIR/frontend_test_report_$TIMESTAMP.html" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>Stage 6 Frontend Test Report</title>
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
        <h1>🧪 Stage 6: Frontend Development Test Report</h1>
        <p><strong>Generated:</strong> $(date)</p>
        <p><strong>Frontend Framework:</strong> React + Next.js + TypeScript</p>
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
            <li><strong>Code Quality:</strong> ESLint, TypeScript type checking</li>
            <li><strong>Unit Tests:</strong> React component testing with Jest & RTL</li>
            <li><strong>Build Tests:</strong> Production build validation</li>
            <li><strong>Bundle Analysis:</strong> Bundle size optimization</li>
            <li><strong>Accessibility:</strong> WCAG 2.1 AA compliance</li>
            <li><strong>E2E Tests:</strong> User workflow validation</li>
        </ul>
    </div>
</body>
</html>
EOF

echo -e "${GREEN}📄 Frontend test report generated: $REPORTS_DIR/frontend_test_report_$TIMESTAMP.html${NC}"

# Final status
if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "${GREEN}🎉 All frontend tests passed successfully!${NC}"
    exit 0
else
    echo -e "${RED}💥 Some tests failed. Please check the reports.${NC}"
    exit 1
fi