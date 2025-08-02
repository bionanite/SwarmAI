#!/bin/bash

# ============================================================================
# Sales Analytics Platform - Continuous Background Monitoring
# Runs monitoring checks automatically after stage completion detection
# ============================================================================

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MONITOR_SCRIPT="$PROJECT_ROOT/scripts/monitor_progress.py"
BASH_MONITOR="$PROJECT_ROOT/scripts/monitor-stage-completion.sh"
CHECKLIST_FILE="$PROJECT_ROOT/TASK_IMPLEMENTATION_CHECKLIST.md"
BUGS_FILE="$PROJECT_ROOT/Bugs.md"

# Configuration
CHECK_INTERVAL=300  # Check every 5 minutes
LOG_FILE="$PROJECT_ROOT/logs/continuous-monitor.log"
PID_FILE="$PROJECT_ROOT/logs/monitor.pid"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')] $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: $1" >> "$LOG_FILE"
}

error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1" >> "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1" >> "$LOG_FILE"
}

# Initialize monitoring
init_monitor() {
    mkdir -p "$(dirname "$LOG_FILE")"
    mkdir -p "$(dirname "$PID_FILE")"
    
    log "🚀 Starting continuous monitoring system..."
    log "Project Root: $PROJECT_ROOT"
    log "Check Interval: ${CHECK_INTERVAL}s"
    log "Log File: $LOG_FILE"
    
    # Save PID for later termination
    echo $$ > "$PID_FILE"
}

# Check if stage completion changed
check_stage_completion_changes() {
    local current_hash
    if [ -f "$CHECKLIST_FILE" ]; then
        current_hash=$(md5sum "$CHECKLIST_FILE" | cut -d' ' -f1)
        
        # Store hash file
        local hash_file="$PROJECT_ROOT/logs/checklist_hash.txt"
        local previous_hash=""
        
        if [ -f "$hash_file" ]; then
            previous_hash=$(cat "$hash_file")
        fi
        
        echo "$current_hash" > "$hash_file"
        
        # Check if changed
        if [ "$current_hash" != "$previous_hash" ] && [ -n "$previous_hash" ]; then
            log "📋 Task checklist changed - triggering monitoring checks"
            return 0
        fi
    fi
    
    return 1
}

# Run monitoring checks
run_monitoring_checks() {
    log "🔍 Running comprehensive monitoring checks..."
    
    # Run Python monitoring script
    if [ -f "$MONITOR_SCRIPT" ]; then
        log "Running Python progress monitor..."
        if python3 "$MONITOR_SCRIPT"; then
            success "Python monitoring completed successfully"
        else
            error "Python monitoring failed"
        fi
    fi
    
    # Run Bash monitoring script
    if [ -f "$BASH_MONITOR" ]; then
        log "Running Bash stage completion check..."
        if bash "$BASH_MONITOR"; then
            success "Bash monitoring completed successfully"
        else
            error "Bash monitoring failed"
        fi
    fi
    
    # Update bugs file timestamp
    if [ -f "$BUGS_FILE" ]; then
        local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
        sed -i.bak "s/\*\*Last Updated\*\*:.*/\*\*Last Updated\*\*: $timestamp (Auto-monitored)/" "$BUGS_FILE"
        rm "${BUGS_FILE}.bak" 2>/dev/null || true
        log "Updated Bugs.md with latest monitoring timestamp"
    fi
}

# Analyze recent changes
analyze_git_changes() {
    if [ -d "$PROJECT_ROOT/.git" ]; then
        # Check for recent commits (last hour)
        local recent_commits=$(git log --since="1 hour ago" --oneline 2>/dev/null | wc -l)
        if [ "$recent_commits" -gt 0 ]; then
            log "📝 Found $recent_commits recent commits - running analysis"
            return 0
        fi
    fi
    return 1
}

# Check for new files in critical directories
check_new_files() {
    local new_files=false
    
    # Check for new Terraform files
    if find "$PROJECT_ROOT/infrastructure/terraform" -name "*.tf" -mmin -$((CHECK_INTERVAL/60)) 2>/dev/null | grep -q .; then
        log "🏗️ New Terraform files detected"
        new_files=true
    fi
    
    # Check for new backend files
    if find "$PROJECT_ROOT/backend" -name "*.py" -mmin -$((CHECK_INTERVAL/60)) 2>/dev/null | grep -q .; then
        log "🔧 New backend files detected"
        new_files=true
    fi
    
    # Check for new frontend files
    if find "$PROJECT_ROOT/sales-analytics-frontend/src" -name "*.tsx" -o -name "*.ts" -mmin -$((CHECK_INTERVAL/60)) 2>/dev/null | grep -q .; then
        log "🎨 New frontend files detected"
        new_files=true
    fi
    
    $new_files
}

# Main monitoring loop
monitor_loop() {
    local force_check=false
    
    while true; do
        # Check various triggers for monitoring
        if check_stage_completion_changes || analyze_git_changes || check_new_files || $force_check; then
            run_monitoring_checks
            force_check=false
        else
            log "No changes detected - skipping checks"
        fi
        
        # Sleep until next check
        log "💤 Sleeping for ${CHECK_INTERVAL}s until next check..."
        sleep $CHECK_INTERVAL
        
        # Force check every hour regardless
        local current_minute=$(date +%M)
        if [ "$current_minute" = "00" ]; then
            log "⏰ Hourly forced check"
            force_check=true
        fi
    done
}

# Cleanup function
cleanup() {
    log "🛑 Stopping continuous monitoring..."
    if [ -f "$PID_FILE" ]; then
        rm "$PID_FILE"
    fi
    exit 0
}

# Signal handlers
trap cleanup SIGTERM SIGINT

# Start monitoring based on argument
case "${1:-}" in
    "start")
        init_monitor
        monitor_loop
        ;;
    "stop")
        if [ -f "$PID_FILE" ]; then
            local pid=$(cat "$PID_FILE")
            if kill -0 "$pid" 2>/dev/null; then
                kill "$pid"
                success "Monitoring stopped (PID: $pid)"
            else
                warning "Monitor process not running"
            fi
            rm -f "$PID_FILE"
        else
            warning "No PID file found - monitor may not be running"
        fi
        ;;
    "status")
        if [ -f "$PID_FILE" ]; then
            local pid=$(cat "$PID_FILE")
            if kill -0 "$pid" 2>/dev/null; then
                success "Monitor running (PID: $pid)"
                exit 0
            else
                error "Monitor not running (stale PID file)"
                rm -f "$PID_FILE"
                exit 1
            fi
        else
            warning "Monitor not running"
            exit 1
        fi
        ;;
    "run-once")
        init_monitor
        run_monitoring_checks
        ;;
    *)
        echo "Usage: $0 {start|stop|status|run-once}"
        echo ""
        echo "Commands:"
        echo "  start     - Start continuous monitoring in background"
        echo "  stop      - Stop running monitor"
        echo "  status    - Check if monitor is running"
        echo "  run-once  - Run monitoring checks once and exit"
        exit 1
        ;;
esac