#!/bin/bash

# ============================================================================
# Sales Analytics Platform - VPC Deployment Script
# Task 1.1.2: VPC & Network Configuration - Deployment Automation
# ============================================================================

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$(dirname "$SCRIPT_DIR")/terraform"
LOG_FILE="$SCRIPT_DIR/vpc-deploy-$(date +%Y%m%d-%H%M%S).log"
ENVIRONMENT="${1:-dev}"
ACTION="${2:-plan}"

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

# Check prerequisites
check_prerequisites() {
    log "Checking prerequisites for VPC deployment..."
    
    # Check if AWS CLI is installed and configured
    if ! command -v aws &> /dev/null; then
        error "AWS CLI is not installed. Please install it first."
        exit 1
    fi
    success "AWS CLI is installed"
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        error "AWS credentials not configured or invalid"
        exit 1
    fi
    
    local ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    local CURRENT_USER=$(aws sts get-caller-identity --query Arn --output text)
    success "AWS credentials valid - Account: $ACCOUNT_ID, User: $CURRENT_USER"
    
    # Check if Terraform is installed
    if ! command -v terraform &> /dev/null; then
        error "Terraform is not installed. Please install it first."
        exit 1
    fi
    
    local TF_VERSION=$(terraform version -json | jq -r '.terraform_version')
    success "Terraform is installed - Version: $TF_VERSION"
    
    # Validate environment
    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        error "Invalid environment: $ENVIRONMENT. Must be one of: dev, staging, prod"
        exit 1
    fi
    success "Environment validation passed: $ENVIRONMENT"
}

# Setup Terraform backend
setup_terraform_backend() {
    log "Setting up Terraform backend for environment: $ENVIRONMENT"
    
    cd "$TERRAFORM_DIR"
    
    # Initialize Terraform
    log "Initializing Terraform..."
    if terraform init; then
        success "Terraform initialization completed"
    else
        error "Terraform initialization failed"
        exit 1
    fi
    
    # Create or select workspace
    log "Setting up Terraform workspace: $ENVIRONMENT"
    if terraform workspace list | grep -q "$ENVIRONMENT"; then
        terraform workspace select "$ENVIRONMENT"
        success "Selected existing workspace: $ENVIRONMENT"
    else
        terraform workspace new "$ENVIRONMENT"
        success "Created new workspace: $ENVIRONMENT"
    fi
    
    cd - > /dev/null
}

# Validate Terraform configuration
validate_terraform() {
    log "Validating Terraform configuration..."
    
    cd "$TERRAFORM_DIR"
    
    # Validate syntax
    if terraform validate; then
        success "Terraform configuration is valid"
    else
        error "Terraform configuration validation failed"
        exit 1
    fi
    
    # Format check
    if terraform fmt -check; then
        success "Terraform formatting is correct"
    else
        warning "Terraform formatting issues found. Running terraform fmt..."
        terraform fmt
        success "Terraform formatting corrected"
    fi
    
    cd - > /dev/null
}

# Plan Terraform deployment
plan_terraform() {
    log "Planning Terraform deployment for $ENVIRONMENT..."
    
    cd "$TERRAFORM_DIR"
    
    local VAR_FILE="environments/$ENVIRONMENT/terraform.tfvars"
    if [[ ! -f "$VAR_FILE" ]]; then
        error "Variable file not found: $VAR_FILE"
        exit 1
    fi
    
    local PLAN_FILE="$ENVIRONMENT.tfplan"
    
    if terraform plan -var-file="$VAR_FILE" -out="$PLAN_FILE"; then
        success "Terraform plan completed successfully"
        log "Plan saved to: $PLAN_FILE"
        
        # Show plan summary
        log "Plan summary:"
        terraform show -json "$PLAN_FILE" | jq -r '.planned_values.root_module.resources[] | "  \(.type).\(.name)"' | sort | uniq -c
    else
        error "Terraform plan failed"
        exit 1
    fi
    
    cd - > /dev/null
}

# Apply Terraform deployment
apply_terraform() {
    log "Applying Terraform deployment for $ENVIRONMENT..."
    
    cd "$TERRAFORM_DIR"
    
    local PLAN_FILE="$ENVIRONMENT.tfplan"
    if [[ ! -f "$PLAN_FILE" ]]; then
        error "Plan file not found: $PLAN_FILE. Run plan first."
        exit 1
    fi
    
    # Confirm before applying
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        warning "You are about to deploy to PRODUCTION environment!"
        read -p "Are you sure you want to continue? (yes/no): " -r
        if [[ ! $REPLY =~ ^yes$ ]]; then
            log "Deployment cancelled by user"
            exit 0
        fi
    fi
    
    if terraform apply "$PLAN_FILE"; then
        success "Terraform deployment completed successfully"
        
        # Show outputs
        log "Deployment outputs:"
        terraform output
    else
        error "Terraform deployment failed"
        exit 1
    fi
    
    cd - > /dev/null
}

# Destroy infrastructure
destroy_terraform() {
    log "Destroying Terraform infrastructure for $ENVIRONMENT..."
    
    cd "$TERRAFORM_DIR"
    
    local VAR_FILE="environments/$ENVIRONMENT/terraform.tfvars"
    if [[ ! -f "$VAR_FILE" ]]; then
        error "Variable file not found: $VAR_FILE"
        exit 1
    fi
    
    # Confirm before destroying
    warning "You are about to DESTROY infrastructure in $ENVIRONMENT environment!"
    read -p "Are you sure you want to continue? (yes/no): " -r
    if [[ ! $REPLY =~ ^yes$ ]]; then
        log "Destroy cancelled by user"
        exit 0
    fi
    
    # Additional confirmation for production
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        warning "This will DESTROY PRODUCTION infrastructure!"
        read -p "Type 'destroy-production' to confirm: " -r
        if [[ ! $REPLY == "destroy-production" ]]; then
            log "Destroy cancelled - confirmation failed"
            exit 0
        fi
    fi
    
    if terraform destroy -var-file="$VAR_FILE" -auto-approve; then
        success "Infrastructure destroyed successfully"
    else
        error "Infrastructure destruction failed"
        exit 1
    fi
    
    cd - > /dev/null
}

# Get deployment status
get_status() {
    log "Getting deployment status for $ENVIRONMENT..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if workspace exists
    if ! terraform workspace list | grep -q "$ENVIRONMENT"; then
        warning "Workspace $ENVIRONMENT does not exist"
        return 1
    fi
    
    terraform workspace select "$ENVIRONMENT"
    
    # Check if state file exists and has resources
    if terraform state list &> /dev/null; then
        local RESOURCE_COUNT=$(terraform state list | wc -l)
        success "Environment $ENVIRONMENT is deployed with $RESOURCE_COUNT resources"
        
        # Show key outputs
        log "Key infrastructure details:"
        echo "  VPC ID: $(terraform output -raw vpc_id 2>/dev/null || echo 'N/A')"
        echo "  VPC CIDR: $(terraform output -raw vpc_cidr_block 2>/dev/null || echo 'N/A')"
        echo "  Public Subnets: $(terraform output -json public_subnet_ids 2>/dev/null | jq -r 'length' || echo 'N/A')"
        echo "  Private Subnets: $(terraform output -json private_subnet_ids 2>/dev/null | jq -r 'length' || echo 'N/A')"
        echo "  Security Groups: $(terraform state list | grep -c aws_security_group || echo 'N/A')"
    else
        warning "Environment $ENVIRONMENT is not deployed"
        return 1
    fi
    
    cd - > /dev/null
}

# Run connectivity test
run_connectivity_test() {
    log "Running connectivity test for $ENVIRONMENT..."
    
    if [[ -f "$SCRIPT_DIR/test-vpc-connectivity.sh" ]]; then
        bash "$SCRIPT_DIR/test-vpc-connectivity.sh" "$ENVIRONMENT"
    else
        warning "Connectivity test script not found"
    fi
}

# Generate deployment report
generate_deployment_report() {
    log "Generating deployment report..."
    
    local REPORT_FILE="$SCRIPT_DIR/vpc-deployment-report-$ENVIRONMENT-$(date +%Y%m%d-%H%M%S).md"
    
    cd "$TERRAFORM_DIR"
    terraform workspace select "$ENVIRONMENT"
    
    cat > "$REPORT_FILE" << EOF
# VPC Deployment Report

**Environment**: $ENVIRONMENT  
**Date**: $(date)  
**Deployment Action**: $ACTION  

## Infrastructure Overview

$(terraform output network_configuration 2>/dev/null | jq -r 'to_entries | map("- **\(.key)**: \(.value)") | join("\n")' || echo "Configuration details not available")

## Security Features

$(terraform output security_features 2>/dev/null | jq -r 'to_entries | map("- **\(.key)**: \(.value)") | join("\n")' || echo "Security details not available")

## Cost Optimization

$(terraform output cost_optimization_features 2>/dev/null | jq -r 'to_entries | map("- **\(.key)**: \(.value)") | join("\n")' || echo "Cost optimization details not available")

## Compliance Features

$(terraform output compliance_features 2>/dev/null | jq -r 'to_entries | map("- **\(.key)**: \(.value)") | join("\n")' || echo "Compliance details not available")

## Resources Created

$(terraform state list 2>/dev/null | sed 's/^/- /' || echo "Resource list not available")

## Next Steps

1. ✅ VPC infrastructure deployed successfully
2. ⏳ Deploy EKS cluster (Task 1.1.3)
3. ⏳ Setup CI/CD pipeline (Task 1.1.4)
4. ⏳ Deploy database infrastructure (Task 1.2)

---
Generated by VPC Deployment Script
EOF
    
    success "Deployment report generated: $REPORT_FILE"
    cd - > /dev/null
}

# Main execution
main() {
    log "Starting VPC deployment process"
    log "Environment: $ENVIRONMENT"
    log "Action: $ACTION"
    
    check_prerequisites
    setup_terraform_backend
    validate_terraform
    
    case "$ACTION" in
        "plan")
            plan_terraform
            ;;
        "apply")
            plan_terraform
            apply_terraform
            generate_deployment_report
            ;;
        "destroy")
            destroy_terraform
            ;;
        "status")
            get_status
            ;;
        "test")
            get_status
            run_connectivity_test
            ;;
        *)
            error "Invalid action: $ACTION. Must be one of: plan, apply, destroy, status, test"
            show_help
            exit 1
            ;;
    esac
    
    success "VPC deployment process completed successfully!"
}

# Help function
show_help() {
    echo "Usage: $0 [ENVIRONMENT] [ACTION]"
    echo ""
    echo "Deploy VPC infrastructure for Sales Analytics Platform"
    echo ""
    echo "Arguments:"
    echo "  ENVIRONMENT    Environment to deploy (dev, staging, prod) [default: dev]"
    echo "  ACTION         Action to perform [default: plan]"
    echo ""
    echo "Actions:"
    echo "  plan           Create deployment plan"
    echo "  apply          Apply deployment plan"
    echo "  destroy        Destroy infrastructure"
    echo "  status         Show deployment status"
    echo "  test           Run connectivity tests"
    echo ""
    echo "Examples:"
    echo "  $0 dev plan"
    echo "  $0 dev apply"
    echo "  $0 prod status"
    echo "  $0 dev test"
    echo ""
}

# Check for help flag
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
    exit 0
fi

# Run main function
main "$@"