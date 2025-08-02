#!/bin/bash

# ============================================================================
# Stage 1 Infrastructure Tests - AWS Infrastructure Validation
# Tests deployed AWS infrastructure components and configurations
# ============================================================================

set -e

# Test configuration
TEST_NAME="AWS Infrastructure Validation"
ENVIRONMENT="${ENVIRONMENT:-dev}"
AWS_REGION="${AWS_REGION:-us-west-2}"
TERRAFORM_DIR="${TERRAFORM_DIR:-../../../infrastructure/terraform}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Test results
TESTS_PASSED=0
TESTS_FAILED=0

# Global variables for infrastructure IDs
VPC_ID=""
PUBLIC_SUBNET_IDS=()
PRIVATE_SUBNET_IDS=()
SECURITY_GROUP_IDS=()

# Functions
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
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

# Get infrastructure details from Terraform outputs
get_infrastructure_details() {
    log "Getting infrastructure details from Terraform outputs..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if workspace exists
    if ! terraform workspace list 2>/dev/null | grep -q "$ENVIRONMENT"; then
        error "Terraform workspace '$ENVIRONMENT' does not exist"
        return 1
    fi
    
    terraform workspace select "$ENVIRONMENT" > /dev/null 2>&1
    
    # Get VPC ID
    VPC_ID=$(terraform output -raw vpc_id 2>/dev/null || echo "")
    if [ -z "$VPC_ID" ]; then
        error "Could not get VPC ID from Terraform outputs"
        return 1
    fi
    
    # Get subnet IDs
    if terraform output -json public_subnet_ids >/dev/null 2>&1; then
        mapfile -t PUBLIC_SUBNET_IDS < <(terraform output -json public_subnet_ids | jq -r '.[]')
    fi
    
    if terraform output -json private_subnet_ids >/dev/null 2>&1; then
        mapfile -t PRIVATE_SUBNET_IDS < <(terraform output -json private_subnet_ids | jq -r '.[]')
    fi
    
    success "Infrastructure details retrieved successfully"
    log "VPC ID: $VPC_ID"
    log "Public subnets: ${#PUBLIC_SUBNET_IDS[@]}"
    log "Private subnets: ${#PRIVATE_SUBNET_IDS[@]}"
}

# Test AWS CLI configuration
test_aws_cli() {
    log "Testing AWS CLI configuration..."
    
    # Check AWS CLI installation
    if ! command -v aws &> /dev/null; then
        error "AWS CLI is not installed"
        return 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity > /dev/null 2>&1; then
        error "AWS credentials not configured or invalid"
        return 1
    fi
    
    local account_id=$(aws sts get-caller-identity --query Account --output text)
    local user_arn=$(aws sts get-caller-identity --query Arn --output text)
    
    success "AWS CLI configured correctly"
    log "Account ID: $account_id"
    log "User ARN: $user_arn"
    log "Region: $AWS_REGION"
}

# Test VPC configuration
test_vpc_configuration() {
    log "Testing VPC configuration..."
    
    if [ -z "$VPC_ID" ]; then
        error "VPC ID not available"
        return 1
    fi
    
    # Get VPC details
    local vpc_info=$(aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$vpc_info" ]; then
        error "VPC $VPC_ID not found in AWS"
        return 1
    fi
    
    # Check VPC state
    local vpc_state=$(echo "$vpc_info" | jq -r '.Vpcs[0].State')
    if [ "$vpc_state" != "available" ]; then
        error "VPC is not in available state: $vpc_state"
        return 1
    fi
    
    # Check CIDR block
    local cidr_block=$(echo "$vpc_info" | jq -r '.Vpcs[0].CidrBlock')
    if [[ ! "$cidr_block" =~ ^10\.0\.0\.0/16$ ]]; then
        error "VPC CIDR block is not as expected: $cidr_block"
        return 1
    fi
    
    # Check DNS support
    local dns_support=$(echo "$vpc_info" | jq -r '.Vpcs[0].EnableDnsSupport')
    local dns_hostnames=$(echo "$vpc_info" | jq -r '.Vpcs[0].EnableDnsHostnames')
    
    if [ "$dns_support" != "true" ]; then
        error "DNS support is not enabled"
        return 1
    fi
    
    if [ "$dns_hostnames" != "true" ]; then
        error "DNS hostnames are not enabled"
        return 1
    fi
    
    success "VPC configuration is correct"
    log "VPC ID: $VPC_ID"
    log "CIDR Block: $cidr_block"
    log "DNS Support: $dns_support"
    log "DNS Hostnames: $dns_hostnames"
}

# Test subnet configuration
test_subnet_configuration() {
    log "Testing subnet configuration..."
    
    # Test public subnets
    if [ ${#PUBLIC_SUBNET_IDS[@]} -eq 0 ]; then
        error "No public subnets found"
        return 1
    fi
    
    for subnet_id in "${PUBLIC_SUBNET_IDS[@]}"; do
        local subnet_info=$(aws ec2 describe-subnets --subnet-ids "$subnet_id" --region "$AWS_REGION" 2>/dev/null || echo "")
        if [ -z "$subnet_info" ]; then
            error "Public subnet $subnet_id not found"
            return 1
        fi
        
        local subnet_state=$(echo "$subnet_info" | jq -r '.Subnets[0].State')
        if [ "$subnet_state" != "available" ]; then
            error "Public subnet $subnet_id is not available: $subnet_state"
            return 1
        fi
        
        local map_public_ip=$(echo "$subnet_info" | jq -r '.Subnets[0].MapPublicIpOnLaunch')
        if [ "$map_public_ip" != "true" ]; then
            error "Public subnet $subnet_id does not auto-assign public IPs"
            return 1
        fi
        
        local az=$(echo "$subnet_info" | jq -r '.Subnets[0].AvailabilityZone')
        log "Public subnet $subnet_id in AZ $az is configured correctly"
    done
    
    success "Public subnets (${#PUBLIC_SUBNET_IDS[@]}) are configured correctly"
    
    # Test private subnets
    if [ ${#PRIVATE_SUBNET_IDS[@]} -eq 0 ]; then
        error "No private subnets found"
        return 1
    fi
    
    for subnet_id in "${PRIVATE_SUBNET_IDS[@]}"; do
        local subnet_info=$(aws ec2 describe-subnets --subnet-ids "$subnet_id" --region "$AWS_REGION" 2>/dev/null || echo "")
        if [ -z "$subnet_info" ]; then
            error "Private subnet $subnet_id not found"
            return 1
        fi
        
        local subnet_state=$(echo "$subnet_info" | jq -r '.Subnets[0].State')
        if [ "$subnet_state" != "available" ]; then
            error "Private subnet $subnet_id is not available: $subnet_state"
            return 1
        fi
        
        local map_public_ip=$(echo "$subnet_info" | jq -r '.Subnets[0].MapPublicIpOnLaunch')
        if [ "$map_public_ip" != "false" ]; then
            error "Private subnet $subnet_id incorrectly auto-assigns public IPs"
            return 1
        fi
        
        local az=$(echo "$subnet_info" | jq -r '.Subnets[0].AvailabilityZone')
        log "Private subnet $subnet_id in AZ $az is configured correctly"
    done
    
    success "Private subnets (${#PRIVATE_SUBNET_IDS[@]}) are configured correctly"
}

# Test Internet Gateway
test_internet_gateway() {
    log "Testing Internet Gateway configuration..."
    
    # Find IGW attached to VPC
    local igw_info=$(aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$igw_info" ] || [ "$(echo "$igw_info" | jq '.InternetGateways | length')" -eq 0 ]; then
        error "No Internet Gateway found attached to VPC $VPC_ID"
        return 1
    fi
    
    local igw_id=$(echo "$igw_info" | jq -r '.InternetGateways[0].InternetGatewayId')
    local igw_state=$(echo "$igw_info" | jq -r '.InternetGateways[0].Attachments[0].State')
    
    if [ "$igw_state" != "available" ]; then
        error "Internet Gateway $igw_id is not in available state: $igw_state"
        return 1
    fi
    
    success "Internet Gateway $igw_id is properly configured and attached"
}

# Test NAT Gateways
test_nat_gateways() {
    log "Testing NAT Gateway configuration..."
    
    # Find NAT Gateways in the VPC
    local nat_info=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$nat_info" ] || [ "$(echo "$nat_info" | jq '.NatGateways | length')" -eq 0 ]; then
        error "No NAT Gateways found in VPC $VPC_ID"
        return 1
    fi
    
    local nat_count=$(echo "$nat_info" | jq '.NatGateways | length')
    local available_nats=0
    
    # Check each NAT Gateway
    for i in $(seq 0 $((nat_count - 1))); do
        local nat_id=$(echo "$nat_info" | jq -r ".NatGateways[$i].NatGatewayId")
        local nat_state=$(echo "$nat_info" | jq -r ".NatGateways[$i].State")
        local subnet_id=$(echo "$nat_info" | jq -r ".NatGateways[$i].SubnetId")
        
        if [ "$nat_state" = "available" ]; then
            available_nats=$((available_nats + 1))
            log "NAT Gateway $nat_id in subnet $subnet_id is available"
        else
            warning "NAT Gateway $nat_id is in state: $nat_state"
        fi
    done
    
    if [ $available_nats -eq 0 ]; then
        error "No NAT Gateways are in available state"
        return 1
    fi
    
    # Check if NAT Gateways are in public subnets
    local nats_in_public=0
    for nat_subnet in $(echo "$nat_info" | jq -r '.NatGateways[].SubnetId'); do
        for public_subnet in "${PUBLIC_SUBNET_IDS[@]}"; do
            if [ "$nat_subnet" = "$public_subnet" ]; then
                nats_in_public=$((nats_in_public + 1))
                break
            fi
        done
    done
    
    if [ $nats_in_public -ne $available_nats ]; then
        error "Not all NAT Gateways are in public subnets"
        return 1
    fi
    
    success "NAT Gateways ($available_nats) are properly configured"
}

# Test Route Tables
test_route_tables() {
    log "Testing Route Table configuration..."
    
    # Get route tables for the VPC
    local rt_info=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$rt_info" ]; then
        error "Could not retrieve route tables for VPC $VPC_ID"
        return 1
    fi
    
    local rt_count=$(echo "$rt_info" | jq '.RouteTables | length')
    if [ $rt_count -lt 2 ]; then
        error "Insufficient route tables found: $rt_count"
        return 1
    fi
    
    # Check for public route table (with IGW route)
    local public_rt_count=$(echo "$rt_info" | jq '[.RouteTables[] | select(.Routes[].GatewayId | startswith("igw-"))] | length')
    if [ $public_rt_count -eq 0 ]; then
        error "No public route table found (no IGW routes)"
        return 1
    fi
    
    # Check for private route tables (with NAT Gateway routes)
    local private_rt_count=$(echo "$rt_info" | jq '[.RouteTables[] | select(.Routes[].NatGatewayId)] | length')
    if [ $private_rt_count -eq 0 ]; then
        warning "No private route table with NAT Gateway found"
    fi
    
    success "Route tables are properly configured"
    log "Total route tables: $rt_count"
    log "Public route tables: $public_rt_count"
    log "Private route tables with NAT: $private_rt_count"
}

# Test Security Groups
test_security_groups() {
    log "Testing Security Group configuration..."
    
    # Get security groups for the VPC
    local sg_info=$(aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$sg_info" ]; then
        error "Could not retrieve security groups for VPC $VPC_ID"
        return 1
    fi
    
    local sg_count=$(echo "$sg_info" | jq '.SecurityGroups | length')
    if [ $sg_count -lt 2 ]; then  # At least default + custom SGs
        error "Insufficient security groups found: $sg_count"
        return 1
    fi
    
    # Check for required security groups by name pattern
    local required_sgs=("alb" "web-app" "api-gateway" "database")
    local found_sgs=0
    
    for required_sg in "${required_sgs[@]}"; do
        local sg_exists=$(echo "$sg_info" | jq -r --arg name "$required_sg" '.SecurityGroups[] | select(.GroupName | contains($name)) | .GroupId' | head -1)
        if [ -n "$sg_exists" ]; then
            found_sgs=$((found_sgs + 1))
            log "Security group for $required_sg found: $sg_exists"
        else
            warning "Security group for $required_sg not found"
        fi
    done
    
    success "Security groups are configured"
    log "Total security groups: $sg_count"
    log "Required security groups found: $found_sgs/${#required_sgs[@]}"
}

# Test VPC Endpoints
test_vpc_endpoints() {
    log "Testing VPC Endpoint configuration..."
    
    # Get VPC endpoints for the VPC
    local endpoint_info=$(aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$endpoint_info" ]; then
        warning "Could not retrieve VPC endpoints (may not be deployed yet)"
        return 0
    fi
    
    local endpoint_count=$(echo "$endpoint_info" | jq '.VpcEndpoints | length')
    if [ $endpoint_count -eq 0 ]; then
        warning "No VPC endpoints found (cost optimization opportunity)"
        return 0
    fi
    
    # Check for S3 endpoint
    local s3_endpoint=$(echo "$endpoint_info" | jq -r '.VpcEndpoints[] | select(.ServiceName | contains("s3")) | .VpcEndpointId' | head -1)
    if [ -n "$s3_endpoint" ]; then
        log "S3 VPC endpoint found: $s3_endpoint"
    else
        warning "S3 VPC endpoint not found"
    fi
    
    # Check for DynamoDB endpoint
    local dynamodb_endpoint=$(echo "$endpoint_info" | jq -r '.VpcEndpoints[] | select(.ServiceName | contains("dynamodb")) | .VpcEndpointId' | head -1)
    if [ -n "$dynamodb_endpoint" ]; then
        log "DynamoDB VPC endpoint found: $dynamodb_endpoint"
    else
        warning "DynamoDB VPC endpoint not found"
    fi
    
    success "VPC endpoints checked ($endpoint_count endpoints)"
}

# Test resource tagging
test_resource_tagging() {
    log "Testing resource tagging compliance..."
    
    # Check VPC tags
    local vpc_tags=$(aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --query 'Vpcs[0].Tags' --region "$AWS_REGION" 2>/dev/null || echo "[]")
    
    local required_tags=("Project" "Environment" "ManagedBy")
    local missing_tags=0
    
    for tag in "${required_tags[@]}"; do
        local tag_value=$(echo "$vpc_tags" | jq -r --arg key "$tag" '.[] | select(.Key == $key) | .Value')
        if [ -n "$tag_value" ] && [ "$tag_value" != "null" ]; then
            log "VPC has required tag $tag: $tag_value"
        else
            warning "VPC missing required tag: $tag"
            missing_tags=$((missing_tags + 1))
        fi
    done
    
    if [ $missing_tags -eq 0 ]; then
        success "Resource tagging compliance verified"
    else
        warning "Resource tagging compliance issues found"
    fi
}

# Test multi-AZ distribution
test_multi_az_distribution() {
    log "Testing multi-AZ distribution..."
    
    # Get unique AZs from subnets
    local public_azs=()
    local private_azs=()
    
    for subnet_id in "${PUBLIC_SUBNET_IDS[@]}"; do
        local az=$(aws ec2 describe-subnets --subnet-ids "$subnet_id" --query 'Subnets[0].AvailabilityZone' --output text --region "$AWS_REGION")
        public_azs+=("$az")
    done
    
    for subnet_id in "${PRIVATE_SUBNET_IDS[@]}"; do
        local az=$(aws ec2 describe-subnets --subnet-ids "$subnet_id" --query 'Subnets[0].AvailabilityZone' --output text --region "$AWS_REGION")
        private_azs+=("$az")
    done
    
    # Get unique AZs
    local unique_public_azs=($(printf "%s\n" "${public_azs[@]}" | sort -u))
    local unique_private_azs=($(printf "%s\n" "${private_azs[@]}" | sort -u))
    
    if [ ${#unique_public_azs[@]} -lt 2 ]; then
        error "Public subnets not distributed across multiple AZs"
        return 1
    fi
    
    if [ ${#unique_private_azs[@]} -lt 2 ]; then
        error "Private subnets not distributed across multiple AZs"
        return 1
    fi
    
    success "Multi-AZ distribution verified"
    log "Public subnet AZs: ${unique_public_azs[*]}"
    log "Private subnet AZs: ${unique_private_azs[*]}"
}

# Main test execution
main() {
    log "Starting AWS Infrastructure validation tests..."
    log "Environment: $ENVIRONMENT"
    log "AWS Region: $AWS_REGION"
    
    # Check prerequisites
    if ! command -v jq &> /dev/null; then
        error "jq is required but not installed"
        exit 2
    fi
    
    # Get infrastructure details first
    get_infrastructure_details || exit 1
    
    # Run all tests
    test_aws_cli
    test_vpc_configuration
    test_subnet_configuration
    test_internet_gateway
    test_nat_gateways
    test_route_tables
    test_security_groups
    test_vpc_endpoints
    test_resource_tagging
    test_multi_az_distribution
    
    # Summary
    log "AWS Infrastructure validation tests completed"
    log "Tests passed: $TESTS_PASSED"
    log "Tests failed: $TESTS_FAILED"
    
    if [ $TESTS_FAILED -eq 0 ]; then
        success "🎉 All AWS Infrastructure validation tests passed!"
        exit 0
    else
        error "❌ $TESTS_FAILED AWS Infrastructure validation tests failed"
        exit 1
    fi
}

# Run tests
main "$@"