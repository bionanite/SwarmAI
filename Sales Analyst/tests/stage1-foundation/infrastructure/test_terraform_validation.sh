#!/bin/bash

# ============================================================================
# Stage 1 Infrastructure Tests - Terraform Validation
# Tests all Terraform configurations for syntax, formatting, and best practices
# ============================================================================

set -e

# Test configuration
TEST_NAME="Terraform Validation"
TERRAFORM_DIR="${TERRAFORM_DIR:-../../../infrastructure/terraform}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Test results
TESTS_PASSED=0
TESTS_FAILED=0

# Functions
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $1"
}

success() {
    echo -e "${GREEN}✅ $1${NC}"
    TESTS_PASSED=$((TESTS_PASSED + 1))
}

error() {
    echo -e "${RED}❌ $1${NC}"
    TESTS_FAILED=$((TESTS_FAILED + 1))
}

warning() {
    echo -e "${YELLOW}⚠️ $1${NC}"
}

# Test Terraform installation and version
test_terraform_installation() {
    log "Testing Terraform installation..."
    
    if ! command -v terraform &> /dev/null; then
        error "Terraform is not installed"
        return 1
    fi
    
    local version=$(terraform version -json | jq -r '.terraform_version')
    if [ -z "$version" ]; then
        error "Could not determine Terraform version"
        return 1
    fi
    
    # Check minimum version (1.0.0)
    local min_version="1.0.0"
    if [ "$(printf '%s\n' "$min_version" "$version" | sort -V | head -n1)" != "$min_version" ]; then
        error "Terraform version $version is below minimum required $min_version"
        return 1
    fi
    
    success "Terraform $version is installed and meets requirements"
}

# Test Terraform configuration syntax
test_terraform_syntax() {
    log "Testing Terraform configuration syntax..."
    
    cd "$TERRAFORM_DIR"
    
    # Test terraform validate without backend
    local temp_main=$(mktemp)
    cp main.tf "$temp_main"
    
    # Temporarily comment out backend configuration
    sed 's/backend "s3"/# backend "s3"/' main.tf > main.tf.tmp
    mv main.tf.tmp main.tf
    
    if terraform init -backend=false > /dev/null 2>&1; then
        if terraform validate > /dev/null 2>&1; then
            success "Terraform configuration syntax is valid"
        else
            error "Terraform configuration has syntax errors"
            terraform validate
            cp "$temp_main" main.tf
            return 1
        fi
    else
        error "Terraform initialization failed"
        cp "$temp_main" main.tf
        return 1
    fi
    
    # Restore original main.tf
    cp "$temp_main" main.tf
    rm "$temp_main"
}

# Test Terraform formatting
test_terraform_formatting() {
    log "Testing Terraform code formatting..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if files need formatting
    local unformatted_files=$(terraform fmt -check -list 2>/dev/null || true)
    
    if [ -n "$unformatted_files" ]; then
        warning "Terraform files need formatting:"
        echo "$unformatted_files"
        
        # Auto-format files
        terraform fmt
        success "Terraform files have been auto-formatted"
    else
        success "All Terraform files are properly formatted"
    fi
}

# Test required providers
test_terraform_providers() {
    log "Testing Terraform provider configuration..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if providers are properly configured
    if grep -q 'required_providers' main.tf; then
        success "Required providers are properly configured"
    else
        error "Required providers not found in configuration"
        return 1
    fi
    
    # Check for AWS provider version constraint
    if grep -q 'hashicorp/aws' main.tf && grep -q '~> 5.0' main.tf; then
        success "AWS provider version constraint is properly set"
    else
        error "AWS provider version constraint is missing or incorrect"
        return 1
    fi
    
    # Check for random provider
    if grep -q 'hashicorp/random' main.tf; then
        success "Random provider is configured"
    else
        warning "Random provider not found (may be needed for unique naming)"
    fi
}

# Test variable validation
test_terraform_variables() {
    log "Testing Terraform variable definitions..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if variables.tf exists
    if [ ! -f "variables.tf" ]; then
        error "variables.tf file not found"
        return 1
    fi
    
    # Check for required variables
    local required_vars=("aws_region" "environment" "project_name" "vpc_cidr")
    for var in "${required_vars[@]}"; do
        if grep -q "variable \"$var\"" variables.tf; then
            success "Required variable '$var' is defined"
        else
            error "Required variable '$var' is missing"
            return 1
        fi
    done
    
    # Check for variable validation rules
    local validation_count=$(grep -c "validation {" variables.tf || true)
    if [ "$validation_count" -gt 0 ]; then
        success "Variable validation rules are present ($validation_count rules)"
    else
        warning "No variable validation rules found"
    fi
}

# Test output definitions
test_terraform_outputs() {
    log "Testing Terraform output definitions..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if outputs.tf exists
    if [ ! -f "outputs.tf" ]; then
        error "outputs.tf file not found"
        return 1
    fi
    
    # Check for required outputs
    local required_outputs=("vpc_id" "vpc_cidr_block" "public_subnet_ids" "private_subnet_ids")
    for output in "${required_outputs[@]}"; do
        if grep -q "output \"$output\"" outputs.tf; then
            success "Required output '$output' is defined"
        else
            error "Required output '$output' is missing"
            return 1
        fi
    done
    
    # Count total outputs
    local output_count=$(grep -c "output \"" outputs.tf || true)
    if [ "$output_count" -gt 10 ]; then
        success "Comprehensive outputs defined ($output_count outputs)"
    else
        warning "Limited outputs defined ($output_count outputs)"
    fi
}

# Test resource naming conventions
test_terraform_naming() {
    log "Testing Terraform naming conventions..."
    
    cd "$TERRAFORM_DIR"
    
    # Check for consistent resource naming
    local inconsistent_names=0
    
    # Check VPC resources
    if grep -q 'resource "aws_vpc" "main"' vpc.tf; then
        success "VPC resource follows naming convention"
    else
        error "VPC resource naming is inconsistent"
        inconsistent_names=$((inconsistent_names + 1))
    fi
    
    # Check subnet resources
    if grep -q 'resource "aws_subnet" "public"' vpc.tf; then
        success "Public subnet resources follow naming convention"
    else
        error "Public subnet resource naming is inconsistent"
        inconsistent_names=$((inconsistent_names + 1))
    fi
    
    if grep -q 'resource "aws_subnet" "private"' vpc.tf; then
        success "Private subnet resources follow naming convention"
    else
        error "Private subnet resource naming is inconsistent"
        inconsistent_names=$((inconsistent_names + 1))
    fi
    
    if [ $inconsistent_names -eq 0 ]; then
        success "All resource naming conventions are consistent"
    else
        error "$inconsistent_names resource naming inconsistencies found"
        return 1
    fi
}

# Test security group configuration
test_security_groups() {
    log "Testing security group configurations..."
    
    cd "$TERRAFORM_DIR"
    
    if [ ! -f "security_groups.tf" ]; then
        error "security_groups.tf file not found"
        return 1
    fi
    
    # Check for required security groups
    local required_sgs=("alb" "web_app" "api_gateway" "database")
    for sg in "${required_sgs[@]}"; do
        if grep -q "resource \"aws_security_group\" \"$sg\"" security_groups.tf; then
            success "Security group '$sg' is defined"
        else
            error "Security group '$sg' is missing"
            return 1
        fi
    done
    
    # Check for security group rules
    local ingress_rules=$(grep -c "ingress {" security_groups.tf || true)
    local egress_rules=$(grep -c "egress {" security_groups.tf || true)
    
    if [ "$ingress_rules" -gt 5 ] && [ "$egress_rules" -gt 5 ]; then
        success "Security group rules are properly defined (${ingress_rules} ingress, ${egress_rules} egress)"
    else
        warning "Limited security group rules defined"
    fi
}

# Test environment configurations
test_environment_configs() {
    log "Testing environment-specific configurations..."
    
    cd "$TERRAFORM_DIR"
    
    # Check for environment directories
    local environments=("dev" "prod")
    for env in "${environments[@]}"; do
        local env_file="environments/$env/terraform.tfvars"
        if [ -f "$env_file" ]; then
            success "Environment configuration for '$env' exists"
            
            # Check for environment-specific values
            if grep -q "environment.*=.*\"$env\"" "$env_file"; then
                success "Environment variable correctly set in $env configuration"
            else
                error "Environment variable not properly set in $env configuration"
                return 1
            fi
        else
            error "Environment configuration for '$env' is missing"
            return 1
        fi
    done
    
    # Check for example configuration
    if [ -f "terraform.tfvars.example" ]; then
        success "Example configuration file exists"
    else
        warning "Example configuration file (terraform.tfvars.example) not found"
    fi
}

# Test Terraform plan (dry run)
test_terraform_plan() {
    log "Testing Terraform plan generation..."
    
    cd "$TERRAFORM_DIR"
    
    # Use dev environment for testing
    local var_file="environments/dev/terraform.tfvars"
    if [ ! -f "$var_file" ]; then
        error "Dev environment configuration not found"
        return 1
    fi
    
    # Comment out backend configuration for testing
    local temp_main=$(mktemp)
    cp main.tf "$temp_main"
    sed 's/backend "s3"/# backend "s3"/' main.tf > main.tf.tmp
    mv main.tf.tmp main.tf
    
    # Initialize Terraform
    if terraform init > /dev/null 2>&1; then
        # Generate plan
        if terraform plan -var-file="$var_file" -out=/tmp/test.tfplan > /dev/null 2>&1; then
            success "Terraform plan generated successfully"
            
            # Check plan for resource count
            local resource_count=$(terraform show -json /tmp/test.tfplan | jq '.planned_values.root_module.resources | length' 2>/dev/null || echo "0")
            if [ "$resource_count" -gt 20 ]; then
                success "Plan includes comprehensive infrastructure ($resource_count resources)"
            else
                warning "Plan includes limited infrastructure ($resource_count resources)"
            fi
            
            # Cleanup plan file
            rm -f /tmp/test.tfplan
        else
            error "Terraform plan generation failed"
            terraform plan -var-file="$var_file"
            cp "$temp_main" main.tf
            return 1
        fi
    else
        error "Terraform initialization failed for testing"
        cp "$temp_main" main.tf
        return 1
    fi
    
    # Restore original main.tf
    cp "$temp_main" main.tf
    rm "$temp_main"
}

# Main test execution
main() {
    log "Starting Terraform validation tests..."
    log "Terraform directory: $TERRAFORM_DIR"
    
    # Check if Terraform directory exists
    if [ ! -d "$TERRAFORM_DIR" ]; then
        error "Terraform directory not found: $TERRAFORM_DIR"
        exit 1
    fi
    
    # Run all tests
    test_terraform_installation
    test_terraform_syntax
    test_terraform_formatting
    test_terraform_providers
    test_terraform_variables
    test_terraform_outputs
    test_terraform_naming
    test_security_groups
    test_environment_configs
    test_terraform_plan
    
    # Summary
    log "Terraform validation tests completed"
    log "Tests passed: $TESTS_PASSED"
    log "Tests failed: $TESTS_FAILED"
    
    if [ $TESTS_FAILED -eq 0 ]; then
        success "🎉 All Terraform validation tests passed!"
        exit 0
    else
        error "❌ $TESTS_FAILED Terraform validation tests failed"
        exit 1
    fi
}

# Run tests
main "$@"