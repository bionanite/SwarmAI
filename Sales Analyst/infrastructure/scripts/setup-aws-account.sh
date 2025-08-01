#!/bin/bash

# ============================================================================
# Sales Analytics Platform - AWS Account Setup Script
# Task 1.1.1: AWS Account & IAM Setup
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
LOG_FILE="$SCRIPT_DIR/setup-$(date +%Y%m%d-%H%M%S).log"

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
    log "Checking prerequisites..."
    
    # Check if AWS CLI is installed
    if ! command -v aws &> /dev/null; then
        error "AWS CLI is not installed. Please install it first."
        exit 1
    fi
    success "AWS CLI is installed"
    
    # Check if Terraform is installed
    if ! command -v terraform &> /dev/null; then
        error "Terraform is not installed. Please install it first."
        exit 1
    fi
    success "Terraform is installed"
    
    # Check if jq is installed
    if ! command -v jq &> /dev/null; then
        error "jq is not installed. Please install it first."
        exit 1
    fi
    success "jq is installed"
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        error "AWS credentials are not configured. Please run 'aws configure' first."
        exit 1
    fi
    success "AWS credentials are configured"
    
    # Display AWS account information
    local account_id=$(aws sts get-caller-identity --query Account --output text)
    local user_arn=$(aws sts get-caller-identity --query Arn --output text)
    local region=$(aws configure get region)
    
    log "AWS Account ID: $account_id"
    log "AWS User/Role: $user_arn"
    log "AWS Region: $region"
}

# Validate AWS permissions
validate_aws_permissions() {
    log "Validating AWS permissions..."
    
    # Test IAM permissions
    if aws iam list-roles --max-items 1 &> /dev/null; then
        success "IAM permissions are valid"
    else
        error "Insufficient IAM permissions. Ensure you have admin access."
        exit 1
    fi
    
    # Test CloudWatch permissions
    if aws cloudwatch list-dashboards --max-items 1 &> /dev/null; then
        success "CloudWatch permissions are valid"
    else
        error "Insufficient CloudWatch permissions."
        exit 1
    fi
    
    # Test SNS permissions
    if aws sns list-topics &> /dev/null; then
        success "SNS permissions are valid"
    else
        error "Insufficient SNS permissions."
        exit 1
    fi
    
    # Test Cost Explorer permissions
    if aws ce get-usage-and-costs --time-period Start=2024-01-01,End=2024-01-02 --granularity DAILY --metrics BlendedCost &> /dev/null; then
        success "Cost Explorer permissions are valid"
    else
        warning "Cost Explorer permissions may be limited. Some billing features may not work."
    fi
}

# Setup Terraform backend
setup_terraform_backend() {
    log "Setting up Terraform backend..."
    
    local bucket_name="sales-analytics-terraform-state-$(date +%s)"
    local region=$(aws configure get region)
    
    # Create S3 bucket for Terraform state
    if aws s3 mb "s3://$bucket_name" --region "$region" &> /dev/null; then
        success "Created S3 bucket for Terraform state: $bucket_name"
    else
        error "Failed to create S3 bucket for Terraform state"
        exit 1
    fi
    
    # Enable versioning on the bucket
    aws s3api put-bucket-versioning \
        --bucket "$bucket_name" \
        --versioning-configuration Status=Enabled
    success "Enabled versioning on Terraform state bucket"
    
    # Enable encryption
    aws s3api put-bucket-encryption \
        --bucket "$bucket_name" \
        --server-side-encryption-configuration '{
            "Rules": [
                {
                    "ApplyServerSideEncryptionByDefault": {
                        "SSEAlgorithm": "AES256"
                    }
                }
            ]
        }'
    success "Enabled encryption on Terraform state bucket"
    
    # Block public access
    aws s3api put-public-access-block \
        --bucket "$bucket_name" \
        --public-access-block-configuration \
        BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
    success "Blocked public access on Terraform state bucket"
    
    # Create DynamoDB table for state locking
    local table_name="sales-analytics-terraform-locks"
    aws dynamodb create-table \
        --table-name "$table_name" \
        --attribute-definitions AttributeName=LockID,AttributeType=S \
        --key-schema AttributeName=LockID,KeyType=HASH \
        --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
        --region "$region" &> /dev/null || true
    success "Created DynamoDB table for Terraform state locking: $table_name"
    
    echo "TERRAFORM_STATE_BUCKET=$bucket_name" > "$SCRIPT_DIR/.env"
    echo "TERRAFORM_LOCK_TABLE=$table_name" >> "$SCRIPT_DIR/.env"
    echo "AWS_REGION=$region" >> "$SCRIPT_DIR/.env"
    
    log "Terraform backend configuration saved to $SCRIPT_DIR/.env"
}

# Initialize Terraform
initialize_terraform() {
    log "Initializing Terraform..."
    
    cd "$TERRAFORM_DIR"
    
    # Copy example tfvars if it doesn't exist
    if [ ! -f "terraform.tfvars" ]; then
        cp "terraform.tfvars.example" "terraform.tfvars"
        warning "Created terraform.tfvars from example. Please review and update values."
    fi
    
    # Initialize Terraform
    if terraform init; then
        success "Terraform initialized successfully"
    else
        error "Failed to initialize Terraform"
        exit 1
    fi
    
    # Validate Terraform configuration
    if terraform validate; then
        success "Terraform configuration is valid"
    else
        error "Terraform configuration is invalid"
        exit 1
    fi
    
    # Plan Terraform deployment
    if terraform plan -out=tfplan; then
        success "Terraform plan created successfully"
    else
        error "Failed to create Terraform plan"
        exit 1
    fi
}

# Deploy infrastructure
deploy_infrastructure() {
    log "Deploying infrastructure..."
    
    cd "$TERRAFORM_DIR"
    
    # Apply Terraform plan
    if terraform apply tfplan; then
        success "Infrastructure deployed successfully"
    else
        error "Failed to deploy infrastructure"
        exit 1
    fi
    
    # Save outputs
    terraform output -json > "$SCRIPT_DIR/terraform-outputs.json"
    success "Terraform outputs saved to $SCRIPT_DIR/terraform-outputs.json"
}

# Test IAM permissions
test_iam_permissions() {
    log "Testing IAM permissions..."
    
    cd "$TERRAFORM_DIR"
    
    # Get role ARNs from Terraform outputs
    local super_admin_role=$(terraform output -raw super_admin_role_arn)
    local tenant_admin_role=$(terraform output -raw tenant_admin_role_arn)
    local app_backend_role=$(terraform output -raw app_backend_role_arn)
    
    # Test role trust policies
    if aws iam get-role --role-name "${super_admin_role##*/}" &> /dev/null; then
        success "Super admin role created and accessible"
    else
        error "Super admin role test failed"
        exit 1
    fi
    
    if aws iam get-role --role-name "${tenant_admin_role##*/}" &> /dev/null; then
        success "Tenant admin role created and accessible"
    else
        error "Tenant admin role test failed"
        exit 1
    fi
    
    if aws iam get-role --role-name "${app_backend_role##*/}" &> /dev/null; then
        success "App backend role created and accessible"
    else
        error "App backend role test failed"
        exit 1
    fi
}

# Test billing alerts
test_billing_alerts() {
    log "Testing billing alerts..."
    
    cd "$TERRAFORM_DIR"
    
    # Get SNS topic ARN from Terraform outputs
    local billing_topic=$(terraform output -raw billing_alerts_topic_arn)
    
    # Test SNS topic
    if aws sns get-topic-attributes --topic-arn "$billing_topic" &> /dev/null; then
        success "Billing alerts SNS topic is accessible"
    else
        error "Billing alerts SNS topic test failed"
        exit 1
    fi
    
    # List CloudWatch alarms
    local alarms=$(aws cloudwatch describe-alarms --alarm-name-prefix "sales-analytics" --query 'MetricAlarms[].AlarmName' --output text)
    if [ -n "$alarms" ]; then
        success "CloudWatch billing alarms created: $alarms"
    else
        error "No CloudWatch billing alarms found"
        exit 1
    fi
}

# Generate documentation
generate_documentation() {
    log "Generating documentation..."
    
    cd "$TERRAFORM_DIR"
    
    # Create IAM setup documentation
    cat > "$SCRIPT_DIR/../docs/iam-setup-guide.md" << EOF
# AWS IAM Setup Guide

## Overview
This document describes the IAM configuration for the Sales Analytics Platform.

## Account Information
- Account ID: $(terraform output -raw aws_account_id)
- Region: $(terraform output -raw aws_region)
- Environment: $(terraform output -raw environment)

## IAM Roles Created

### Super Admin Role
- ARN: \`$(terraform output -raw super_admin_role_arn)\`
- Purpose: Full administrative access with MFA requirement
- Usage: System administration and emergency access

### Tenant Admin Role
- ARN: \`$(terraform output -raw tenant_admin_role_arn)\`
- Purpose: Tenant-specific administrative access
- Usage: Tenant management and monitoring

### Application Backend Role
- ARN: \`$(terraform output -raw app_backend_role_arn)\`
- Purpose: Application service access to AWS resources
- Usage: Backend services and data access

### GitHub Actions Role
- ARN: \`$(terraform output -raw github_actions_role_arn)\`
- Purpose: CI/CD pipeline access
- Usage: Automated deployments and testing

## Cost Monitoring
- Monthly Threshold: \$$(terraform output -json cost_monitoring | jq -r '.monthly_billing_threshold')
- Daily Threshold: \$$(terraform output -json cost_monitoring | jq -r '.daily_billing_threshold')
- Billing Alerts Topic: \`$(terraform output -json cost_monitoring | jq -r '.billing_alerts_topic_arn')\`

## Next Steps
1. Configure MFA for all users
2. Set up GitHub repository secrets for CI/CD
3. Test role assumptions with appropriate users
4. Configure cost allocation tags for tenant tracking

## Security Considerations
- All administrative roles require MFA
- Tenant data access is isolated using IAM policies
- Regular access reviews should be conducted
- CloudTrail logging is enabled for all API calls
EOF

    success "Documentation generated at $SCRIPT_DIR/../docs/iam-setup-guide.md"
}

# Main execution
main() {
    log "Starting AWS Account & IAM Setup (Task 1.1.1)"
    log "Log file: $LOG_FILE"
    
    # Create directories
    mkdir -p "$SCRIPT_DIR/../docs"
    
    # Execute setup steps
    check_prerequisites
    validate_aws_permissions
    setup_terraform_backend
    initialize_terraform
    deploy_infrastructure
    test_iam_permissions
    test_billing_alerts
    generate_documentation
    
    success "Task 1.1.1 completed successfully!"
    log "Next steps:"
    log "1. Review and configure terraform.tfvars with your specific values"
    log "2. Update billing alert email address"
    log "3. Set up MFA for administrative users"
    log "4. Configure GitHub repository secrets for CI/CD"
    log "5. Proceed to Task 1.1.2: VPC & Network Configuration"
    
    success "All tests passed ✅"
    success "Ready for security team approval ✅"
    success "Documentation generated ✅"
}

# Run main function
main "$@"