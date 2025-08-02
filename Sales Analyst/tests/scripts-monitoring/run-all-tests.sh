#!/bin/bash

# 🧪 Scripts & Monitoring - Test Runner
# Comprehensive test suite for monitoring and deployment scripts

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPTS_DIR="$PROJECT_ROOT/scripts"
REPORTS_DIR="$TEST_DIR/reports"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# Create reports directory
mkdir -p "$REPORTS_DIR"

echo -e "${BLUE}🧪 Sales Analytics Platform - Scripts & Monitoring Tests${NC}"
echo -e "${BLUE}================================================================${NC}"
echo "Test Directory: $TEST_DIR"
echo "Scripts Directory: $SCRIPTS_DIR"
echo "Reports Directory: $REPORTS_DIR"
echo "Timestamp: $TIMESTAMP"
echo ""

# Test environment setup
export PYTHONPATH="$PROJECT_ROOT:$PYTHONPATH"
export TEST_ENVIRONMENT="true"
export MONITORING_ENV="test"
export LOG_LEVEL="DEBUG"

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

# Function to check script existence
check_script_exists() {
    local script_path="$1"
    local script_name="$2"
    
    if [ -f "$script_path" ]; then
        echo -e "${GREEN}✅ Found $script_name at $script_path${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠️ Script $script_name not found at $script_path${NC}"
        return 1
    fi
}

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

echo -e "${BLUE}🔍 Checking Script Availability${NC}"
echo "================================="

# Check for monitoring scripts
check_script_exists "$SCRIPTS_DIR/monitor_progress.py" "Monitor Progress Script"
check_script_exists "$SCRIPTS_DIR/continuous-monitor.sh" "Continuous Monitor Script"
check_script_exists "$SCRIPTS_DIR/monitor-stage-completion.sh" "Stage Completion Monitor"

echo ""

echo -e "${BLUE}🚀 Starting Scripts & Monitoring Tests${NC}"
echo "========================================"
echo ""

# 1. Unit Tests for Python Scripts
echo -e "${BLUE}🧪 UNIT TESTS${NC}"
echo "=============="

run_test_suite "Monitor Progress Script Unit Tests" \
    "pytest unit-tests/monitoring-scripts/test_monitor_progress.py -v --cov=scripts.monitor_progress --cov-report=html:$REPORTS_DIR/monitor-coverage" \
    "required"
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi

# Test other monitoring utilities if they exist
if [ -f "unit-tests/monitoring-scripts/test_deployment_scripts.py" ]; then
    run_test_suite "Deployment Scripts Unit Tests" \
        "pytest unit-tests/monitoring-scripts/test_deployment_scripts.py -v" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
fi

echo ""

# 2. Script Execution Tests
echo -e "${BLUE}🔧 SCRIPT EXECUTION TESTS${NC}"
echo "=========================="

# Test monitor_progress.py if it exists
if [ -f "$SCRIPTS_DIR/monitor_progress.py" ]; then
    run_test_suite "Monitor Progress Script Execution" \
        "cd $SCRIPTS_DIR && python monitor_progress.py --test-mode --no-notifications" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
fi

# Test shell scripts syntax
if [ -f "$SCRIPTS_DIR/continuous-monitor.sh" ]; then
    run_test_suite "Continuous Monitor Script Syntax Check" \
        "bash -n $SCRIPTS_DIR/continuous-monitor.sh" \
        "required"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
fi

if [ -f "$SCRIPTS_DIR/monitor-stage-completion.sh" ]; then
    run_test_suite "Stage Completion Monitor Script Syntax Check" \
        "bash -n $SCRIPTS_DIR/monitor-stage-completion.sh" \
        "required"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
fi

echo ""

# 3. Integration Tests
echo -e "${BLUE}🔗 INTEGRATION TESTS${NC}"
echo "==================="

# Test script integration if integration tests exist
if [ -d "integration/monitoring-integration" ]; then
    run_test_suite "Monitoring System Integration" \
        "pytest integration/monitoring-integration/ -v" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
fi

echo ""

# 4. Performance Tests
echo -e "${BLUE}⚡ PERFORMANCE TESTS${NC}"
echo "==================="

# Test script performance if performance tests exist
if [ -d "performance/script-performance" ]; then
    run_test_suite "Script Performance Tests" \
        "pytest performance/script-performance/ -v" \
        "optional"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
fi

echo ""

# 5. Configuration Validation
echo -e "${BLUE}⚙️ CONFIGURATION VALIDATION${NC}"
echo "============================"

# Check for configuration files and validate them
config_files=(
    "$PROJECT_ROOT/.github/workflows/ci.yml"
    "$PROJECT_ROOT/infrastructure/terraform/variables.tf"
)

for config_file in "${config_files[@]}"; do
    if [ -f "$config_file" ]; then
        case "$config_file" in
            *.yml|*.yaml)
                if command -v yamllint &> /dev/null; then
                    run_test_suite "YAML Validation: $(basename $config_file)" \
                        "yamllint $config_file" \
                        "optional"
                    TOTAL_TESTS=$((TOTAL_TESTS + 1))
                    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
                fi
                ;;
            *.tf)
                if command -v terraform &> /dev/null; then
                    run_test_suite "Terraform Validation: $(basename $config_file)" \
                        "cd $(dirname $config_file) && terraform validate" \
                        "optional"
                    TOTAL_TESTS=$((TOTAL_TESTS + 1))
                    if [ $? -eq 0 ]; then PASSED_TESTS=$((PASSED_TESTS + 1)); else FAILED_TESTS=$((FAILED_TESTS + 1)); fi
                fi
                ;;
        esac
    fi
done

echo ""

# Generate Test Summary Report
echo -e "${BLUE}📊 TEST SUMMARY${NC}"
echo "================"
echo "Total Tests: $TOTAL_TESTS"
echo -e "Passed: ${GREEN}$PASSED_TESTS${NC}"
echo -e "Failed: ${RED}$FAILED_TESTS${NC}"
if [ $TOTAL_TESTS -gt 0 ]; then
    echo "Success Rate: $(( PASSED_TESTS * 100 / TOTAL_TESTS ))%"
else
    echo "Success Rate: N/A (No tests executed)"
fi
echo ""

# Generate HTML Report
cat > "$REPORTS_DIR/scripts_monitoring_report_$TIMESTAMP.html" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>Scripts & Monitoring Test Report</title>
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
        <h1>🧪 Scripts & Monitoring Test Report</h1>
        <p><strong>Generated:</strong> $(date)</p>
        <p><strong>Test Environment:</strong> ${TEST_ENVIRONMENT:-development}</p>
    </div>
    
    <div class="summary">
        <h2>📊 Test Summary</h2>
        <table>
            <tr><th>Metric</th><th>Value</th></tr>
            <tr><td>Total Tests</td><td>$TOTAL_TESTS</td></tr>
            <tr><td>Passed</td><td class="pass">$PASSED_TESTS</td></tr>
            <tr><td>Failed</td><td class="fail">$FAILED_TESTS</td></tr>
            <tr><td>Success Rate</td><td>$([ $TOTAL_TESTS -gt 0 ] && echo "$(( PASSED_TESTS * 100 / TOTAL_TESTS ))%" || echo "N/A")</td></tr>
        </table>
    </div>
    
    <div class="test-section">
        <h2>🎯 Test Categories</h2>
        <ul>
            <li><strong>Unit Tests:</strong> Individual script functionality testing</li>
            <li><strong>Script Execution:</strong> Script syntax and execution validation</li>
            <li><strong>Integration Tests:</strong> Monitoring system integration</li>
            <li><strong>Performance Tests:</strong> Script execution performance</li>
            <li><strong>Configuration Validation:</strong> Configuration file validation</li>
        </ul>
    </div>
    
    <div class="test-section">
        <h2>📋 Scripts Tested</h2>
        <ul>
            <li>monitor_progress.py - Progress monitoring functionality</li>
            <li>continuous-monitor.sh - Continuous monitoring system</li>
            <li>monitor-stage-completion.sh - Stage completion monitoring</li>
        </ul>
    </div>
</body>
</html>
EOF

echo -e "${GREEN}📄 Scripts & Monitoring test report generated: $REPORTS_DIR/scripts_monitoring_report_$TIMESTAMP.html${NC}"

# Final status
if [ $TOTAL_TESTS -eq 0 ]; then
    echo -e "${YELLOW}⚠️ No tests were executed. Please ensure test files are present.${NC}"
    exit 0
elif [ $FAILED_TESTS -eq 0 ]; then
    echo -e "${GREEN}🎉 All scripts & monitoring tests passed successfully!${NC}"
    exit 0
else
    echo -e "${RED}💥 Some tests failed. Please check the reports.${NC}"
    exit 1
fi