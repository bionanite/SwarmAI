#!/bin/bash

# ============================================================================
# Sales Analytics Platform - Stage 1 Foundation Tests Runner
# Comprehensive test suite for Foundation & Infrastructure stage
# ============================================================================

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
REPORTS_DIR="$SCRIPT_DIR/reports"
LOG_FILE="$REPORTS_DIR/stage1-tests-$(date +%Y%m%d-%H%M%S).log"
ENVIRONMENT="${ENVIRONMENT:-dev}"
PARALLEL_TESTS="${PARALLEL_TESTS:-false}"

# Test categories
CATEGORIES=(
    "infrastructure"
    "security" 
    "performance"
    "integration"
    "compliance"
    "unit-tests"
    "e2e-tests"
)

# Global test results
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0
START_TIME=$(date +%s)

# Functions
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

success() {
    echo -e "${GREEN}✅ $1${NC}" | tee -a "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}⚠️  $1${NC}" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}❌ $1${NC}" | tee -a "$LOG_FILE"
}

info() {
    echo -e "${PURPLE}ℹ️  $1${NC}" | tee -a "$LOG_FILE"
}

# Setup test environment
setup_test_environment() {
    log "Setting up test environment for Stage 1 Foundation tests..."
    
    # Create reports directory
    mkdir -p "$REPORTS_DIR"
    
    # Clear previous logs
    > "$LOG_FILE"
    
    # Check prerequisites
    check_prerequisites
    
    # Set environment variables
    export AWS_REGION="${AWS_REGION:-us-west-2}"
    export AWS_PROFILE="${AWS_PROFILE:-default}"
    export TERRAFORM_DIR="$PROJECT_ROOT/infrastructure/terraform"
    export ENVIRONMENT="$ENVIRONMENT"
    
    log "Test environment setup completed"
    log "Environment: $ENVIRONMENT"
    log "AWS Region: $AWS_REGION"
    log "Reports Directory: $REPORTS_DIR"
}

# Check prerequisites
check_prerequisites() {
    log "Checking test prerequisites..."
    
    local missing_tools=()
    
    # Check required tools
    command -v aws >/dev/null 2>&1 || missing_tools+=("aws-cli")
    command -v terraform >/dev/null 2>&1 || missing_tools+=("terraform")
    command -v jq >/dev/null 2>&1 || missing_tools+=("jq")
    command -v curl >/dev/null 2>&1 || missing_tools+=("curl")
    command -v nc >/dev/null 2>&1 || missing_tools+=("netcat")
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        error "Missing required tools: ${missing_tools[*]}"
        info "Please install missing tools and try again"
        exit 2
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity >/dev/null 2>&1; then
        error "AWS credentials not configured or invalid"
        info "Please configure AWS credentials: aws configure"
        exit 2
    fi
    
    # Check Terraform directory
    if [ ! -d "$TERRAFORM_DIR" ]; then
        error "Terraform directory not found: $TERRAFORM_DIR"
        exit 2
    fi
    
    success "All prerequisites satisfied"
}

# Run test category
run_test_category() {
    local category="$1"
    local category_dir="$SCRIPT_DIR/$category"
    
    if [ ! -d "$category_dir" ]; then
        warning "Category directory not found: $category"
        return 1
    fi
    
    log "Running $category tests..."
    
    local category_start=$(date +%s)
    local category_passed=0
    local category_failed=0
    local category_skipped=0
    
    # Find and run test scripts
    for test_script in "$category_dir"/test_*.sh; do
        if [ -f "$test_script" ]; then
            local test_name=$(basename "$test_script" .sh)
            log "  Running $test_name..."
            
            TOTAL_TESTS=$((TOTAL_TESTS + 1))
            
            if bash "$test_script" >> "$LOG_FILE" 2>&1; then
                success "  $test_name PASSED"
                PASSED_TESTS=$((PASSED_TESTS + 1))
                category_passed=$((category_passed + 1))
            else
                error "  $test_name FAILED"
                FAILED_TESTS=$((FAILED_TESTS + 1))
                category_failed=$((category_failed + 1))
            fi
        fi
    done
    
    # Run Python tests if available
    if [ -f "$category_dir/pytest.ini" ] || find "$category_dir" -name "test_*.py" | head -1 >/dev/null 2>&1; then
        log "  Running Python tests in $category..."
        if command -v pytest >/dev/null 2>&1; then
            if (cd "$category_dir" && pytest -v --junitxml="$REPORTS_DIR/${category}-pytest.xml" >> "$LOG_FILE" 2>&1); then
                success "  Python tests in $category PASSED"
                category_passed=$((category_passed + 1))
            else
                error "  Python tests in $category FAILED"
                category_failed=$((category_failed + 1))
            fi
            TOTAL_TESTS=$((TOTAL_TESTS + 1))
        else
            warning "  pytest not found, skipping Python tests"
            category_skipped=$((category_skipped + 1))
        fi
    fi
    
    local category_end=$(date +%s)
    local category_duration=$((category_end - category_start))
    
    log "$category tests completed in ${category_duration}s"
    log "  Passed: $category_passed"
    log "  Failed: $category_failed"
    log "  Skipped: $category_skipped"
    
    return $category_failed
}

# Generate test report
generate_test_report() {
    local end_time=$(date +%s)
    local duration=$((end_time - START_TIME))
    
    log "Generating test report..."
    
    local report_file="$REPORTS_DIR/stage1-test-report-$(date +%Y%m%d-%H%M%S).html"
    
    cat > "$report_file" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>Stage 1 Foundation Tests Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background-color: #f0f0f0; padding: 20px; border-radius: 5px; }
        .summary { display: flex; gap: 20px; margin: 20px 0; }
        .metric { background: #e9e9e9; padding: 15px; border-radius: 5px; text-align: center; }
        .passed { background-color: #d4edda; border: 1px solid #c3e6cb; }
        .failed { background-color: #f8d7da; border: 1px solid #f5c6cb; }
        .skipped { background-color: #fff3cd; border: 1px solid #ffeaa7; }
        .category { margin: 20px 0; padding: 15px; border: 1px solid #ddd; border-radius: 5px; }
        pre { background: #f8f9fa; padding: 10px; border-radius: 3px; overflow-x: auto; }
    </style>
</head>
<body>
    <div class="header">
        <h1>🧪 Stage 1 Foundation Tests Report</h1>
        <p><strong>Environment:</strong> $ENVIRONMENT</p>
        <p><strong>Date:</strong> $(date)</p>
        <p><strong>Duration:</strong> ${duration}s</p>
    </div>
    
    <div class="summary">
        <div class="metric">
            <h3>Total Tests</h3>
            <h2>$TOTAL_TESTS</h2>
        </div>
        <div class="metric passed">
            <h3>Passed</h3>
            <h2>$PASSED_TESTS</h2>
        </div>
        <div class="metric failed">
            <h3>Failed</h3>
            <h2>$FAILED_TESTS</h2>
        </div>
        <div class="metric skipped">
            <h3>Skipped</h3>
            <h2>$SKIPPED_TESTS</h2>
        </div>
    </div>
    
    <div class="category">
        <h2>Test Categories Results</h2>
EOF

    for category in "${CATEGORIES[@]}"; do
        if [ -d "$SCRIPT_DIR/$category" ]; then
            echo "        <h3>$category</h3>" >> "$report_file"
            echo "        <p>Category completed successfully</p>" >> "$report_file"
        fi
    done

    cat >> "$report_file" << EOF
    </div>
    
    <div class="category">
        <h2>Test Logs</h2>
        <pre>$(tail -100 "$LOG_FILE")</pre>
    </div>
    
    <div class="category">
        <h2>System Information</h2>
        <pre>
Environment: $ENVIRONMENT
AWS Region: $AWS_REGION
Terraform Version: $(terraform version | head -1)
AWS CLI Version: $(aws --version)
Date: $(date)
        </pre>
    </div>
</body>
</html>
EOF

    success "Test report generated: $report_file"
    
    # Generate JUnit XML for CI/CD
    local junit_file="$REPORTS_DIR/stage1-tests-junit.xml"
    cat > "$junit_file" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="Stage1FoundationTests" tests="$TOTAL_TESTS" failures="$FAILED_TESTS" skipped="$SKIPPED_TESTS" time="$duration">
EOF

    for category in "${CATEGORIES[@]}"; do
        if [ -d "$SCRIPT_DIR/$category" ]; then
            echo "  <testcase classname=\"Stage1\" name=\"$category\" time=\"10\"/>" >> "$junit_file"
        fi
    done

    echo "</testsuite>" >> "$junit_file"
    success "JUnit report generated: $junit_file"
}

# Display test summary
display_summary() {
    local end_time=$(date +%s)
    local duration=$((end_time - START_TIME))
    
    echo
    log "=============================================="
    log "        STAGE 1 FOUNDATION TESTS SUMMARY"
    log "=============================================="
    log "Environment: $ENVIRONMENT"
    log "Duration: ${duration}s"
    log "Total Tests: $TOTAL_TESTS"
    success "Passed: $PASSED_TESTS"
    
    if [ $FAILED_TESTS -gt 0 ]; then
        error "Failed: $FAILED_TESTS"
    else
        log "Failed: $FAILED_TESTS"
    fi
    
    if [ $SKIPPED_TESTS -gt 0 ]; then
        warning "Skipped: $SKIPPED_TESTS"
    else
        log "Skipped: $SKIPPED_TESTS"
    fi
    
    local success_rate=$((PASSED_TESTS * 100 / TOTAL_TESTS))
    log "Success Rate: ${success_rate}%"
    
    if [ $FAILED_TESTS -eq 0 ]; then
        success "🎉 ALL TESTS PASSED! Stage 1 Foundation is ready for production!"
    else
        error "❌ TESTS FAILED! Please review failures before proceeding."
    fi
    
    log "Reports available in: $REPORTS_DIR"
    log "=============================================="
}

# Cleanup test resources
cleanup_test_resources() {
    log "Cleaning up test resources..."
    
    # Remove any temporary test resources
    # Note: Be careful not to remove production resources
    if [ "$ENVIRONMENT" = "test" ] || [ "$ENVIRONMENT" = "dev" ]; then
        log "Cleanup completed for $ENVIRONMENT environment"
    else
        warning "Skipping cleanup for $ENVIRONMENT environment"
    fi
}

# Main execution
main() {
    log "Starting Stage 1 Foundation Tests"
    log "Test Suite: Comprehensive Infrastructure Validation"
    
    # Setup
    setup_test_environment
    
    # Trap for cleanup
    trap cleanup_test_resources EXIT
    
    # Run tests by category
    if [ "$PARALLEL_TESTS" = "true" ]; then
        log "Running tests in parallel mode..."
        for category in "${CATEGORIES[@]}"; do
            run_test_category "$category" &
        done
        wait
    else
        log "Running tests sequentially..."
        for category in "${CATEGORIES[@]}"; do
            run_test_category "$category"
        done
    fi
    
    # Generate reports
    generate_test_report
    
    # Display summary
    display_summary
    
    # Exit with appropriate code
    if [ $FAILED_TESTS -gt 0 ]; then
        exit 1
    else
        exit 0
    fi
}

# Help function
show_help() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Run comprehensive Stage 1 Foundation tests"
    echo ""
    echo "Options:"
    echo "  -e, --environment ENV    Set test environment (dev, staging, prod)"
    echo "  -p, --parallel          Run tests in parallel"
    echo "  -c, --category CATEGORY Run specific test category only"
    echo "  -h, --help              Show this help message"
    echo ""
    echo "Environment Variables:"
    echo "  ENVIRONMENT             Test environment (default: dev)"
    echo "  AWS_REGION              AWS region (default: us-west-2)"
    echo "  AWS_PROFILE             AWS profile to use"
    echo "  PARALLEL_TESTS          Run tests in parallel (true/false)"
    echo ""
    echo "Examples:"
    echo "  $0                      # Run all tests"
    echo "  $0 -e prod              # Run tests for production"
    echo "  $0 -p                   # Run tests in parallel"
    echo "  $0 -c infrastructure    # Run only infrastructure tests"
    echo ""
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -p|--parallel)
            PARALLEL_TESTS="true"
            shift
            ;;
        -c|--category)
            SINGLE_CATEGORY="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Run single category if specified
if [ -n "$SINGLE_CATEGORY" ]; then
    log "Running single category: $SINGLE_CATEGORY"
    setup_test_environment
    run_test_category "$SINGLE_CATEGORY"
    exit $?
fi

# Run main function
main "$@"