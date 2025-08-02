#!/bin/bash

# ============================================================================
# Sales Analytics Platform - Stage Completion Monitoring Script
# Automatically checks for issues and bugs after each stage completion
# ============================================================================

set -e

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BUGS_FILE="$PROJECT_ROOT/Bugs.md"
CHECKLIST_FILE="$PROJECT_ROOT/TASK_IMPLEMENTATION_CHECKLIST.md"
LOG_FILE="$PROJECT_ROOT/logs/stage-monitoring.log"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $1" >> "$LOG_FILE"
}

success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: $1" >> "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1" >> "$LOG_FILE"
}

error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1" >> "$LOG_FILE"
}

# Initialize logging
init_logging() {
    mkdir -p "$(dirname "$LOG_FILE")"
    touch "$LOG_FILE"
    log "Starting stage completion monitoring..."
}

# Check Stage 1.1: AWS Infrastructure Setup
check_stage_1_1() {
    log "Checking Stage 1.1: AWS Infrastructure Setup..."
    
    local issues=0
    
    # Check 1.1.1: AWS Account & IAM Setup
    if [ -f "$PROJECT_ROOT/infrastructure/terraform/monitoring.tf" ]; then
        if grep -q "aws_iam_role" "$PROJECT_ROOT/infrastructure/terraform/monitoring.tf"; then
            success "1.1.1: IAM setup found in monitoring.tf"
        else
            error "1.1.1: IAM roles not found in monitoring.tf"
            ((issues++))
        fi
    else
        error "1.1.1: monitoring.tf file missing"
        ((issues++))
    fi
    
    # Check 1.1.2: VPC & Network Configuration
    if [ -f "$PROJECT_ROOT/infrastructure/terraform/vpc.tf" ]; then
        if grep -q "aws_vpc" "$PROJECT_ROOT/infrastructure/terraform/vpc.tf"; then
            success "1.1.2: VPC configuration found"
        else
            error "1.1.2: VPC resources not found in vpc.tf"
            ((issues++))
        fi
    else
        error "1.1.2: vpc.tf file missing"
        ((issues++))
    fi
    
    # Check 1.1.3: EKS Kubernetes Cluster Setup
    if [ -f "$PROJECT_ROOT/infrastructure/terraform/eks.tf" ]; then
        success "1.1.3: EKS configuration found"
    else
        error "1.1.3: EKS cluster configuration missing"
        ((issues++))
    fi
    
    # Check 1.1.4: CI/CD Pipeline Setup
    if [ -d "$PROJECT_ROOT/.github/workflows" ]; then
        local workflow_count=$(find "$PROJECT_ROOT/.github/workflows" -name "*.yml" -o -name "*.yaml" | wc -l)
        if [ $workflow_count -gt 0 ]; then
            success "1.1.4: GitHub Actions workflows found ($workflow_count files)"
        else
            error "1.1.4: No GitHub Actions workflow files found"
            ((issues++))
        fi
    else
        error "1.1.4: .github/workflows directory missing"
        ((issues++))
    fi
    
    return $issues
}

# Check Stage 1.2: Database Setup & Schema
check_stage_1_2() {
    log "Checking Stage 1.2: Database Setup & Schema..."
    
    local issues=0
    
    # Check 1.2.1: RDS PostgreSQL Deployment
    if [ -f "$PROJECT_ROOT/infrastructure/terraform/rds.tf" ]; then
        success "1.2.1: RDS configuration found"
    else
        error "1.2.1: RDS configuration missing"
        ((issues++))
    fi
    
    # Check 1.2.2: Schema Implementation
    if [ -f "$PROJECT_ROOT/DATABASE_SCHEMA.sql" ]; then
        success "1.2.2: Database schema file exists"
        
        # Check if schema has been applied (look for migration files)
        if [ -d "$PROJECT_ROOT/database/migrations" ]; then
            success "1.2.2: Migration directory found"
        else
            warning "1.2.2: Migration directory not found - schema may not be deployed"
            ((issues++))
        fi
    else
        error "1.2.2: DATABASE_SCHEMA.sql file missing"
        ((issues++))
    fi
    
    # Check 1.2.3: Migration System Setup
    if [ -f "$PROJECT_ROOT/database/flyway.conf" ] || [ -f "$PROJECT_ROOT/database/flyway.toml" ]; then
        success "1.2.3: Flyway configuration found"
    else
        error "1.2.3: Flyway migration system not configured"
        ((issues++))
    fi
    
    return $issues
}

# Check Stage 1.3: Core Authentication System
check_stage_1_3() {
    log "Checking Stage 1.3: Core Authentication System..."
    
    local issues=0
    
    # Check for authentication service directory
    if [ -d "$PROJECT_ROOT/backend/services/auth" ]; then
        success "1.3.1: Authentication service directory found"
        
        # Check for key authentication files
        local auth_files=("main.py" "models.py" "routes.py" "security.py")
        for file in "${auth_files[@]}"; do
            if [ -f "$PROJECT_ROOT/backend/services/auth/$file" ]; then
                success "1.3.1: $file found"
            else
                error "1.3.1: $file missing in auth service"
                ((issues++))
            fi
        done
    else
        error "1.3.1: Authentication service directory missing"
        ((issues++))
    fi
    
    # Check for MFA implementation
    if [ -f "$PROJECT_ROOT/backend/services/auth/mfa.py" ]; then
        success "1.3.2: MFA implementation found"
    else
        error "1.3.2: MFA implementation missing"
        ((issues++))
    fi
    
    return $issues
}

# Check Stage 1.4: Multi-Tenant Architecture
check_stage_1_4() {
    log "Checking Stage 1.4: Multi-Tenant Architecture..."
    
    local issues=0
    
    # Check for tenant middleware
    if [ -f "$PROJECT_ROOT/backend/core/middleware/tenant.py" ]; then
        success "1.4.1: Tenant middleware found"
    else
        error "1.4.1: Tenant middleware missing"
        ((issues++))
    fi
    
    # Check for tenant-aware database components
    if [ -f "$PROJECT_ROOT/backend/core/database/tenant_aware.py" ]; then
        success "1.4.2: Tenant-aware database layer found"
    else
        error "1.4.2: Tenant-aware database layer missing"
        ((issues++))
    fi
    
    return $issues
}

# Check Stage 2: Core Backend Services
check_stage_2() {
    log "Checking Stage 2: Core Backend Services..."
    
    local issues=0
    
    # Check for backend application structure
    if [ -d "$PROJECT_ROOT/backend" ]; then
        success "2.x: Backend directory found"
        
        # Check for main application file
        if [ -f "$PROJECT_ROOT/backend/main.py" ] || [ -f "$PROJECT_ROOT/backend/app.py" ]; then
            success "2.x: Main backend application file found"
        else
            error "2.x: Main backend application file missing"
            ((issues++))
        fi
        
        # Check for API services
        local services=("tenant" "user" "product" "sales")
        for service in "${services[@]}"; do
            if [ -d "$PROJECT_ROOT/backend/services/$service" ]; then
                success "2.x: $service service directory found"
            else
                error "2.x: $service service directory missing"
                ((issues++))
            fi
        done
    else
        error "2.x: Backend directory missing - no backend services implemented"
        ((issues++))
    fi
    
    return $issues
}

# Check Stage 6: Frontend Development
check_stage_6() {
    log "Checking Stage 6: Frontend Development..."
    
    local issues=0
    
    # Check frontend application structure
    if [ -d "$PROJECT_ROOT/sales-analytics-frontend" ]; then
        success "6.1: Frontend directory found"
        
        # Check package.json dependencies
        if [ -f "$PROJECT_ROOT/sales-analytics-frontend/package.json" ]; then
            # Check for key dependencies mentioned in README
            local required_deps=("react-query" "zod" "@radix-ui" "recharts")
            for dep in "${required_deps[@]}"; do
                if grep -q "\"$dep\"" "$PROJECT_ROOT/sales-analytics-frontend/package.json"; then
                    success "6.1: $dep dependency found"
                else
                    warning "6.1: $dep dependency missing - may need to install"
                fi
            done
        fi
        
        # Check for custom components
        if [ -d "$PROJECT_ROOT/sales-analytics-frontend/src/components/ui" ]; then
            local component_count=$(find "$PROJECT_ROOT/sales-analytics-frontend/src/components" -name "*.tsx" -o -name "*.ts" | wc -l)
            if [ $component_count -gt 0 ]; then
                success "6.2: UI components found ($component_count files)"
            else
                warning "6.2: No custom UI components found"
            fi
        else
            warning "6.2: UI components directory structure incomplete"
        fi
        
        # Check if still using default Next.js page
        if [ -f "$PROJECT_ROOT/sales-analytics-frontend/src/app/page.tsx" ]; then
            if grep -q "Get started by editing" "$PROJECT_ROOT/sales-analytics-frontend/src/app/page.tsx"; then
                warning "6.1: Still using default Next.js starter page"
            else
                success "6.1: Custom home page implemented"
            fi
        fi
    else
        error "6.1: Frontend directory missing"
        ((issues++))
    fi
    
    return $issues
}

# Update bugs file with findings
update_bugs_file() {
    local total_issues=$1
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    log "Updating Bugs.md with latest findings..."
    
    # Create backup of current bugs file
    if [ -f "$BUGS_FILE" ]; then
        cp "$BUGS_FILE" "${BUGS_FILE}.backup"
    fi
    
    # Update timestamp in bugs file
    if [ -f "$BUGS_FILE" ]; then
        sed -i.bak "s/\*\*Last Updated\*\*:.*/\*\*Last Updated\*\*: $timestamp/" "$BUGS_FILE"
        rm "${BUGS_FILE}.bak"
    fi
    
    log "Bugs.md updated with latest review timestamp"
}

# Generate summary report
generate_summary_report() {
    local total_issues=$1
    
    log "=== STAGE COMPLETION MONITORING SUMMARY ==="
    log "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
    log "Total Issues Found: $total_issues"
    
    if [ $total_issues -eq 0 ]; then
        success "✅ No critical issues found - ready for next stage"
    elif [ $total_issues -le 5 ]; then
        warning "⚠️  Minor issues found - review and fix before proceeding"
    else
        error "❌ Multiple critical issues found - immediate attention required"
    fi
    
    log "Detailed findings logged to: $LOG_FILE"
    log "Issues tracked in: $BUGS_FILE"
    log "Fix plan available in: STAGE_COMPLETION_FIX_PLAN.md"
}

# Run background monitoring (optional)
run_background_monitoring() {
    log "Starting background monitoring mode..."
    
    while true; do
        main
        log "Monitoring cycle completed. Sleeping for 1 hour..."
        sleep 3600  # Check every hour
    done
}

# Main monitoring function
main() {
    local total_issues=0
    
    init_logging
    
    log "🔍 Starting comprehensive stage completion check..."
    
    # Check each stage
    check_stage_1_1; total_issues=$((total_issues + $?))
    check_stage_1_2; total_issues=$((total_issues + $?))
    check_stage_1_3; total_issues=$((total_issues + $?))
    check_stage_1_4; total_issues=$((total_issues + $?))
    check_stage_2; total_issues=$((total_issues + $?))
    check_stage_6; total_issues=$((total_issues + $?))
    
    # Update documentation
    update_bugs_file $total_issues
    
    # Generate summary
    generate_summary_report $total_issues
    
    return $total_issues
}

# Handle script arguments
case "${1:-}" in
    "background")
        run_background_monitoring
        ;;
    "summary")
        generate_summary_report 0
        ;;
    *)
        main
        ;;
esac