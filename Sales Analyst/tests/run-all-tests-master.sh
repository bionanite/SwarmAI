#!/bin/bash

# 🧪 Sales Analytics Platform - Master Test Runner
# Executes all test suites across all stages and generates comprehensive reports

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
TEST_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$TEST_ROOT/.." && pwd)"
REPORTS_DIR="$TEST_ROOT/master-reports"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
MASTER_REPORT="$REPORTS_DIR/master_test_report_$TIMESTAMP.html"

# Create master reports directory
mkdir -p "$REPORTS_DIR"

# Banner
echo -e "${PURPLE}╔══════════════════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${PURPLE}║                   🧪 SALES ANALYTICS PLATFORM - MASTER TEST RUNNER                    ║${NC}"
echo -e "${PURPLE}║                                 Comprehensive Test Suite                                ║${NC}"
echo -e "${PURPLE}╚══════════════════════════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${CYAN}📁 Test Root Directory: $TEST_ROOT${NC}"
echo -e "${CYAN}📁 Project Root: $PROJECT_ROOT${NC}"
echo -e "${CYAN}📊 Master Report: $MASTER_REPORT${NC}"
echo -e "${CYAN}🕐 Execution Time: $(date)${NC}"
echo ""

# Test execution configuration
PARALLEL_EXECUTION=${PARALLEL_EXECUTION:-false}
CONTINUE_ON_FAILURE=${CONTINUE_ON_FAILURE:-true}
GENERATE_COVERAGE=${GENERATE_COVERAGE:-true}

echo -e "${BLUE}⚙️ Test Configuration${NC}"
echo "======================"
echo "Parallel Execution: $PARALLEL_EXECUTION"
echo "Continue on Failure: $CONTINUE_ON_FAILURE"
echo "Generate Coverage: $GENERATE_COVERAGE"
echo ""

# Test stage definitions
declare -A TEST_STAGES=(
    ["stage1-foundation"]="Foundation & Infrastructure"
    ["stage2-core-backend"]="Core Backend Services"
    ["stage3-data-integration"]="Data Integration Layer"
    ["stage4-analytics-roi"]="Analytics & ROI Engine"
    ["stage5-ai-ml"]="AI/ML Infrastructure"
    ["stage6-frontend"]="Frontend Development"
    ["scripts-monitoring"]="Scripts & Monitoring"
)

# Result tracking
declare -A STAGE_RESULTS=()
declare -A STAGE_DURATIONS=()
declare -A STAGE_REPORTS=()

TOTAL_STAGES=${#TEST_STAGES[@]}
PASSED_STAGES=0
FAILED_STAGES=0
SKIPPED_STAGES=0

# Function to execute a test stage
run_stage_tests() {
    local stage_dir="$1"
    local stage_name="$2"
    local start_time=$(date +%s)
    
    echo -e "${YELLOW}🔄 Executing: $stage_name${NC}"
    echo -e "${YELLOW}📁 Directory: $stage_dir${NC}"
    echo ""
    
    if [ ! -d "$TEST_ROOT/$stage_dir" ]; then
        echo -e "${RED}❌ Stage directory not found: $TEST_ROOT/$stage_dir${NC}"
        STAGE_RESULTS["$stage_dir"]="SKIPPED"
        SKIPPED_STAGES=$((SKIPPED_STAGES + 1))
        return 1
    fi
    
    if [ ! -f "$TEST_ROOT/$stage_dir/run-all-tests.sh" ]; then
        echo -e "${YELLOW}⚠️ Test runner not found for $stage_name, skipping...${NC}"
        STAGE_RESULTS["$stage_dir"]="SKIPPED"
        SKIPPED_STAGES=$((SKIPPED_STAGES + 1))
        return 1
    fi
    
    # Make test runner executable
    chmod +x "$TEST_ROOT/$stage_dir/run-all-tests.sh"
    
    # Execute stage tests
    if cd "$TEST_ROOT/$stage_dir" && ./run-all-tests.sh; then
        echo -e "${GREEN}✅ $stage_name: PASSED${NC}"
        STAGE_RESULTS["$stage_dir"]="PASSED"
        PASSED_STAGES=$((PASSED_STAGES + 1))
        
        # Collect stage report if exists
        if [ -d "reports" ]; then
            latest_report=$(ls -t reports/*.html 2>/dev/null | head -1)
            if [ -n "$latest_report" ]; then
                STAGE_REPORTS["$stage_dir"]="$latest_report"
            fi
        fi
        
        return 0
    else
        echo -e "${RED}❌ $stage_name: FAILED${NC}"
        STAGE_RESULTS["$stage_dir"]="FAILED"
        FAILED_STAGES=$((FAILED_STAGES + 1))
        
        if [ "$CONTINUE_ON_FAILURE" = "false" ]; then
            echo -e "${RED}💥 Stopping execution due to failure in $stage_name${NC}"
            exit 1
        fi
        
        return 1
    fi
    
    local end_time=$(date +%s)
    STAGE_DURATIONS["$stage_dir"]=$((end_time - start_time))
}

# Function to run tests in parallel
run_parallel_tests() {
    echo -e "${BLUE}🚀 Running tests in parallel...${NC}"
    echo ""
    
    local pids=()
    
    for stage_dir in "${!TEST_STAGES[@]}"; do
        stage_name="${TEST_STAGES[$stage_dir]}"
        (run_stage_tests "$stage_dir" "$stage_name") &
        pids+=($!)
    done
    
    # Wait for all parallel processes
    for pid in "${pids[@]}"; do
        wait "$pid"
    done
}

# Function to run tests sequentially
run_sequential_tests() {
    echo -e "${BLUE}🚀 Running tests sequentially...${NC}"
    echo ""
    
    local stage_order=(
        "stage1-foundation"
        "stage2-core-backend"
        "stage3-data-integration"
        "stage4-analytics-roi"
        "stage5-ai-ml"
        "stage6-frontend"
        "scripts-monitoring"
    )
    
    for stage_dir in "${stage_order[@]}"; do
        if [[ -v TEST_STAGES["$stage_dir"] ]]; then
            stage_name="${TEST_STAGES[$stage_dir]}"
            echo -e "${PURPLE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
            echo -e "${PURPLE}🎯 STAGE: $stage_name${NC}"
            echo -e "${PURPLE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
            echo ""
            
            run_stage_tests "$stage_dir" "$stage_name"
            echo ""
        fi
    done
}

# Execute tests based on configuration
execution_start_time=$(date +%s)

if [ "$PARALLEL_EXECUTION" = "true" ]; then
    run_parallel_tests
else
    run_sequential_tests
fi

execution_end_time=$(date +%s)
total_execution_time=$((execution_end_time - execution_start_time))

# Generate comprehensive summary
echo -e "${PURPLE}╔══════════════════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${PURPLE}║                                   📊 MASTER TEST SUMMARY                                ║${NC}"
echo -e "${PURPLE}╚══════════════════════════════════════════════════════════════════════════════════════╝${NC}"
echo ""

echo -e "${BLUE}🎯 Overall Results${NC}"
echo "=================="
echo "Total Stages: $TOTAL_STAGES"
echo -e "Passed: ${GREEN}$PASSED_STAGES${NC}"
echo -e "Failed: ${RED}$FAILED_STAGES${NC}"
echo -e "Skipped: ${YELLOW}$SKIPPED_STAGES${NC}"
echo "Success Rate: $(( PASSED_STAGES * 100 / TOTAL_STAGES ))%"
echo "Total Execution Time: ${total_execution_time}s"
echo ""

echo -e "${BLUE}📋 Stage-by-Stage Results${NC}"
echo "=========================="
for stage_dir in "${!TEST_STAGES[@]}"; do
    stage_name="${TEST_STAGES[$stage_dir]}"
    result="${STAGE_RESULTS[$stage_dir]}"
    duration="${STAGE_DURATIONS[$stage_dir]:-0}"
    
    case "$result" in
        "PASSED")
            echo -e "${GREEN}✅ $stage_name ($stage_dir) - ${duration}s${NC}"
            ;;
        "FAILED")
            echo -e "${RED}❌ $stage_name ($stage_dir) - ${duration}s${NC}"
            ;;
        "SKIPPED")
            echo -e "${YELLOW}⏭️ $stage_name ($stage_dir) - SKIPPED${NC}"
            ;;
        *)
            echo -e "${YELLOW}❓ $stage_name ($stage_dir) - UNKNOWN${NC}"
            ;;
    esac
done
echo ""

# Generate Master HTML Report
echo -e "${BLUE}📄 Generating Master Report...${NC}"

cat > "$MASTER_REPORT" << EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sales Analytics Platform - Master Test Report</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f8f9fa;
            color: #333;
        }
        .header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 30px;
            border-radius: 10px;
            text-align: center;
            margin-bottom: 30px;
            box-shadow: 0 4px 6px rgba(0,0,0,0.1);
        }
        .header h1 {
            margin: 0;
            font-size: 2.5em;
            font-weight: 300;
        }
        .summary {
            background: white;
            padding: 25px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        .summary h2 {
            color: #4a5568;
            margin-top: 0;
            border-bottom: 2px solid #e2e8f0;
            padding-bottom: 10px;
        }
        .metrics {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 20px;
            margin: 20px 0;
        }
        .metric-card {
            background: #f7fafc;
            padding: 20px;
            border-radius: 8px;
            text-align: center;
            border-left: 4px solid #4299e1;
        }
        .metric-value {
            font-size: 2em;
            font-weight: bold;
            color: #2d3748;
        }
        .metric-label {
            color: #718096;
            font-size: 0.9em;
            margin-top: 5px;
        }
        .stages-section {
            background: white;
            padding: 25px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        .stage-item {
            display: flex;
            align-items: center;
            padding: 15px;
            margin: 10px 0;
            border-radius: 8px;
            background: #f8f9fa;
            border-left: 4px solid #e2e8f0;
        }
        .stage-item.passed {
            border-left-color: #48bb78;
            background: #f0fff4;
        }
        .stage-item.failed {
            border-left-color: #f56565;
            background: #fffbf0;
        }
        .stage-item.skipped {
            border-left-color: #ed8936;
            background: #fffaf0;
        }
        .stage-status {
            font-weight: bold;
            margin-right: 15px;
            padding: 5px 10px;
            border-radius: 20px;
            font-size: 0.8em;
        }
        .status-passed {
            background: #c6f6d5;
            color: #22543d;
        }
        .status-failed {
            background: #fed7d7;
            color: #742a2a;
        }
        .status-skipped {
            background: #feebc8;
            color: #7b341e;
        }
        .stage-name {
            flex-grow: 1;
            font-weight: 500;
        }
        .stage-duration {
            color: #718096;
            font-size: 0.9em;
        }
        .footer {
            text-align: center;
            padding: 30px;
            color: #718096;
            border-top: 1px solid #e2e8f0;
            margin-top: 30px;
        }
        .success-rate {
            font-size: 1.2em;
            font-weight: bold;
            margin: 15px 0;
        }
        .success-rate.high { color: #38a169; }
        .success-rate.medium { color: #d69e2e; }
        .success-rate.low { color: #e53e3e; }
    </style>
</head>
<body>
    <div class="header">
        <h1>🧪 Sales Analytics Platform</h1>
        <p>Master Test Report - $(date)</p>
    </div>
    
    <div class="summary">
        <h2>📊 Test Execution Summary</h2>
        <div class="metrics">
            <div class="metric-card">
                <div class="metric-value">$TOTAL_STAGES</div>
                <div class="metric-label">Total Stages</div>
            </div>
            <div class="metric-card">
                <div class="metric-value" style="color: #38a169;">$PASSED_STAGES</div>
                <div class="metric-label">Passed</div>
            </div>
            <div class="metric-card">
                <div class="metric-value" style="color: #e53e3e;">$FAILED_STAGES</div>
                <div class="metric-label">Failed</div>
            </div>
            <div class="metric-card">
                <div class="metric-value" style="color: #d69e2e;">$SKIPPED_STAGES</div>
                <div class="metric-label">Skipped</div>
            </div>
        </div>
        
        <div class="success-rate $([ $((PASSED_STAGES * 100 / TOTAL_STAGES)) -ge 90 ] && echo "high" || ([ $((PASSED_STAGES * 100 / TOTAL_STAGES)) -ge 70 ] && echo "medium" || echo "low"))">
            Overall Success Rate: $(( PASSED_STAGES * 100 / TOTAL_STAGES ))%
        </div>
        
        <p><strong>Total Execution Time:</strong> ${total_execution_time}s</p>
        <p><strong>Execution Mode:</strong> $([ "$PARALLEL_EXECUTION" = "true" ] && echo "Parallel" || echo "Sequential")</p>
    </div>
    
    <div class="stages-section">
        <h2>🎯 Stage Results</h2>
EOF

# Add stage results to HTML report
for stage_dir in "${!TEST_STAGES[@]}"; do
    stage_name="${TEST_STAGES[$stage_dir]}"
    result="${STAGE_RESULTS[$stage_dir]}"
    duration="${STAGE_DURATIONS[$stage_dir]:-0}"
    
    case "$result" in
        "PASSED")
            status_class="passed"
            status_text="PASSED"
            status_style="status-passed"
            ;;
        "FAILED")
            status_class="failed"
            status_text="FAILED"
            status_style="status-failed"
            ;;
        "SKIPPED")
            status_class="skipped"
            status_text="SKIPPED"
            status_style="status-skipped"
            ;;
        *)
            status_class="skipped"
            status_text="UNKNOWN"
            status_style="status-skipped"
            ;;
    esac
    
    cat >> "$MASTER_REPORT" << EOF
        <div class="stage-item $status_class">
            <span class="stage-status $status_style">$status_text</span>
            <span class="stage-name">$stage_name</span>
            <span class="stage-duration">${duration}s</span>
        </div>
EOF
done

# Close HTML report
cat >> "$MASTER_REPORT" << EOF
    </div>
    
    <div class="footer">
        <p>Generated by Sales Analytics Platform Test Suite</p>
        <p>Execution completed at $(date)</p>
    </div>
</body>
</html>
EOF

echo -e "${GREEN}✅ Master test report generated: $MASTER_REPORT${NC}"
echo ""

# Final status and exit code
if [ $FAILED_STAGES -eq 0 ] && [ $SKIPPED_STAGES -eq 0 ]; then
    echo -e "${GREEN}🎉 ALL TESTS PASSED SUCCESSFULLY! 🎉${NC}"
    exit 0
elif [ $PASSED_STAGES -gt 0 ] && [ $FAILED_STAGES -eq 0 ]; then
    echo -e "${YELLOW}⚠️ Tests completed with some stages skipped${NC}"
    exit 0
elif [ $PASSED_STAGES -gt $FAILED_STAGES ]; then
    echo -e "${YELLOW}⚠️ Tests completed with some failures${NC}"
    exit 1
else
    echo -e "${RED}💥 MAJORITY OF TESTS FAILED${NC}"
    exit 1
fi