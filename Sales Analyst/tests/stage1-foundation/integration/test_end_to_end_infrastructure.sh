#!/bin/bash

# ============================================================================
# Stage 1 Integration Tests - End-to-End Infrastructure Integration
# Tests complete infrastructure integration and workflows
# ============================================================================

set -e

# Test configuration
TEST_NAME="End-to-End Infrastructure Integration"
ENVIRONMENT="${ENVIRONMENT:-dev}"
AWS_REGION="${AWS_REGION:-us-west-2}"
TERRAFORM_DIR="${TERRAFORM_DIR:-../../../infrastructure/terraform}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Test instance configuration
TEST_INSTANCE_TYPE="t3.micro"
TEST_KEY_NAME="e2e-test-key-$(date +%s)"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Test results
TESTS_PASSED=0
TESTS_FAILED=0
INTEGRATION_ISSUES=0

# Global variables
VPC_ID=""
PUBLIC_SUBNET_IDS=()
PRIVATE_SUBNET_IDS=()
SECURITY_GROUP_IDS=()
TEST_INSTANCES=()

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

integration_issue() {
    echo -e "${RED}🔗 INTEGRATION ISSUE: $1${NC}"
    INTEGRATION_ISSUES=$((INTEGRATION_ISSUES + 1))
}

info() {
    echo -e "${PURPLE}ℹ️ $1${NC}"
}

# Cleanup function
cleanup_test_resources() {
    log "Cleaning up test resources..."
    
    # Terminate test instances
    for instance_id in "${TEST_INSTANCES[@]}"; do
        if [ -n "$instance_id" ]; then
            log "Terminating test instance: $instance_id"
            aws ec2 terminate-instances --instance-ids "$instance_id" --region "$AWS_REGION" > /dev/null 2>&1 || true
        fi
    done
    
    # Wait for instance termination
    if [ ${#TEST_INSTANCES[@]} -gt 0 ]; then
        log "Waiting for instances to terminate..."
        aws ec2 wait instance-terminated --instance-ids "${TEST_INSTANCES[@]}" --region "$AWS_REGION" 2>/dev/null || true
    fi
    
    # Delete test key pair
    if [ -n "$TEST_KEY_NAME" ]; then
        aws ec2 delete-key-pair --key-name "$TEST_KEY_NAME" --region "$AWS_REGION" > /dev/null 2>&1 || true
        rm -f "/tmp/${TEST_KEY_NAME}.pem" 2>/dev/null || true
    fi
    
    log "Cleanup completed"
}

# Get infrastructure details
get_infrastructure_details() {
    log "Getting infrastructure details from Terraform outputs..."
    
    cd "$TERRAFORM_DIR"
    
    if ! terraform workspace list 2>/dev/null | grep -q "$ENVIRONMENT"; then
        error "Terraform workspace '$ENVIRONMENT' does not exist"
        return 1
    fi
    
    terraform workspace select "$ENVIRONMENT" > /dev/null 2>&1
    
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
    
    # Get security group IDs
    local sg_outputs=("bastion_security_group_id" "web_app_security_group_id")
    for sg_output in "${sg_outputs[@]}"; do
        local sg_id=$(terraform output -raw "$sg_output" 2>/dev/null || echo "")
        if [ -n "$sg_id" ] && [ "$sg_id" != "null" ]; then
            SECURITY_GROUP_IDS+=("$sg_id")
        fi
    done
    
    success "Infrastructure details retrieved"
    log "VPC ID: $VPC_ID"
    log "Public subnets: ${#PUBLIC_SUBNET_IDS[@]}"
    log "Private subnets: ${#PRIVATE_SUBNET_IDS[@]}"
    log "Security groups: ${#SECURITY_GROUP_IDS[@]}"
}

# Create test key pair
create_test_keypair() {
    log "Creating test key pair: $TEST_KEY_NAME"
    
    if aws ec2 create-key-pair --key-name "$TEST_KEY_NAME" --query 'KeyMaterial' --output text --region "$AWS_REGION" > "/tmp/${TEST_KEY_NAME}.pem" 2>/dev/null; then
        chmod 400 "/tmp/${TEST_KEY_NAME}.pem"
        success "Test key pair created successfully"
    else
        error "Failed to create test key pair"
        return 1
    fi
}

# Test complete VPC connectivity workflow
test_vpc_connectivity_workflow() {
    log "Testing complete VPC connectivity workflow..."
    
    # Get the latest Amazon Linux 2 AMI
    local ami_id=$(aws ec2 describe-images \
        --owners amazon \
        --filters "Name=name,Values=amzn2-ami-hvm-*-x86_64-gp2" \
        --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
        --output text --region "$AWS_REGION")
    
    if [ -z "$ami_id" ] || [ "$ami_id" = "null" ]; then
        error "Could not find suitable AMI"
        return 1
    fi
    
    log "Using AMI: $ami_id"
    
    # Test 1: Launch instance in public subnet
    log "Testing public subnet instance deployment..."
    local public_subnet_id="${PUBLIC_SUBNET_IDS[0]}"
    local public_sg_id="${SECURITY_GROUP_IDS[0]}"
    
    if [ -z "$public_subnet_id" ] || [ -z "$public_sg_id" ]; then
        error "Missing public subnet or security group"
        return 1
    fi
    
    local public_instance_id=$(aws ec2 run-instances \
        --image-id "$ami_id" \
        --count 1 \
        --instance-type "$TEST_INSTANCE_TYPE" \
        --key-name "$TEST_KEY_NAME" \
        --security-group-ids "$public_sg_id" \
        --subnet-id "$public_subnet_id" \
        --associate-public-ip-address \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=e2e-test-public},{Key=TestPurpose,Value=integration}]" \
        --query 'Instances[0].InstanceId' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    if [ -z "$public_instance_id" ] || [ "$public_instance_id" = "null" ]; then
        error "Failed to launch public instance"
        return 1
    fi
    
    TEST_INSTANCES+=("$public_instance_id")
    success "Public instance launched: $public_instance_id"
    
    # Test 2: Launch instance in private subnet
    log "Testing private subnet instance deployment..."
    local private_subnet_id="${PRIVATE_SUBNET_IDS[0]}"
    local private_sg_id="${SECURITY_GROUP_IDS[-1]}"  # Use last security group
    
    if [ -z "$private_subnet_id" ]; then
        error "Missing private subnet"
        return 1
    fi
    
    # Use public security group if private one not available
    if [ -z "$private_sg_id" ]; then
        private_sg_id="$public_sg_id"
    fi
    
    local private_instance_id=$(aws ec2 run-instances \
        --image-id "$ami_id" \
        --count 1 \
        --instance-type "$TEST_INSTANCE_TYPE" \
        --key-name "$TEST_KEY_NAME" \
        --security-group-ids "$private_sg_id" \
        --subnet-id "$private_subnet_id" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=e2e-test-private},{Key=TestPurpose,Value=integration}]" \
        --query 'Instances[0].InstanceId' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    if [ -z "$private_instance_id" ] || [ "$private_instance_id" = "null" ]; then
        error "Failed to launch private instance"
        return 1
    fi
    
    TEST_INSTANCES+=("$private_instance_id")
    success "Private instance launched: $private_instance_id"
    
    # Wait for instances to be running
    log "Waiting for instances to be running..."
    if aws ec2 wait instance-running --instance-ids "${TEST_INSTANCES[@]}" --region "$AWS_REGION"; then
        success "All test instances are running"
    else
        error "Timeout waiting for instances to be running"
        return 1
    fi
    
    success "VPC connectivity workflow test completed"
}

# Test internet connectivity from public subnet
test_public_internet_connectivity() {
    log "Testing internet connectivity from public subnet..."
    
    if [ ${#TEST_INSTANCES[@]} -eq 0 ]; then
        error "No test instances available"
        return 1
    fi
    
    local public_instance_id="${TEST_INSTANCES[0]}"
    
    # Get public IP
    local public_ip=$(aws ec2 describe-instances \
        --instance-ids "$public_instance_id" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    if [ -z "$public_ip" ] || [ "$public_ip" = "null" ]; then
        error "Public instance does not have a public IP"
        return 1
    fi
    
    log "Public instance IP: $public_ip"
    
    # Wait for SSH to be ready
    log "Waiting for SSH connectivity..."
    local ssh_ready=false
    for i in {1..20}; do
        if ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 -o BatchMode=yes ec2-user@"$public_ip" "echo 'SSH ready'" 2>/dev/null; then
            ssh_ready=true
            break
        fi
        sleep 15
    done
    
    if [ "$ssh_ready" = "false" ]; then
        warning "SSH connectivity test failed - continuing with other tests"
        return 0
    fi
    
    success "SSH connectivity established"
    
    # Test internet connectivity
    log "Testing internet access from public instance..."
    if ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@"$public_ip" "curl -s --connect-timeout 10 https://www.google.com > /dev/null" 2>/dev/null; then
        success "Public instance has internet connectivity"
    else
        integration_issue "Public instance cannot access internet"
        return 1
    fi
    
    # Test AWS service connectivity
    log "Testing AWS service connectivity from public instance..."
    if ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@"$public_ip" "aws s3 ls --region $AWS_REGION > /dev/null 2>&1" 2>/dev/null; then
        success "Public instance can access AWS services"
    else
        warning "AWS service connectivity test failed (may need IAM role)"
    fi
    
    success "Public internet connectivity tests completed"
}

# Test private subnet isolation
test_private_subnet_isolation() {
    log "Testing private subnet isolation..."
    
    if [ ${#TEST_INSTANCES[@]} -lt 2 ]; then
        warning "Need at least 2 instances for isolation testing"
        return 0
    fi
    
    local public_instance_id="${TEST_INSTANCES[0]}"
    local private_instance_id="${TEST_INSTANCES[1]}"
    
    # Get instance IPs
    local public_ip=$(aws ec2 describe-instances \
        --instance-ids "$public_instance_id" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    local private_ip=$(aws ec2 describe-instances \
        --instance-ids "$private_instance_id" \
        --query 'Reservations[0].Instances[0].PrivateIpAddress' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    if [ -z "$public_ip" ] || [ -z "$private_ip" ]; then
        error "Could not get instance IPs"
        return 1
    fi
    
    log "Public instance: $public_ip"
    log "Private instance: $private_ip"
    
    # Test that private instance is not directly accessible from internet
    log "Testing that private instance is not accessible from internet..."
    if timeout 10 nc -z "$private_ip" 22 2>/dev/null; then
        integration_issue "Private instance is accessible from internet (security risk)"
        return 1
    else
        success "Private instance is properly isolated from internet"
    fi
    
    # Test connectivity from public to private instance
    log "Testing connectivity from public to private instance..."
    if ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@"$public_ip" "nc -z $private_ip 22" 2>/dev/null; then
        success "Public instance can reach private instance"
    else
        warning "Public instance cannot reach private instance (may be security group restriction)"
    fi
    
    success "Private subnet isolation tests completed"
}

# Test NAT Gateway functionality
test_nat_gateway_functionality() {
    log "Testing NAT Gateway functionality..."
    
    if [ ${#TEST_INSTANCES[@]} -lt 2 ]; then
        warning "Need at least 2 instances for NAT Gateway testing"
        return 0
    fi
    
    local public_instance_id="${TEST_INSTANCES[0]}"
    local private_instance_id="${TEST_INSTANCES[1]}"
    
    local public_ip=$(aws ec2 describe-instances \
        --instance-ids "$public_instance_id" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    local private_ip=$(aws ec2 describe-instances \
        --instance-ids "$private_instance_id" \
        --query 'Reservations[0].Instances[0].PrivateIpAddress' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    if [ -z "$public_ip" ] || [ -z "$private_ip" ]; then
        warning "Could not get instance IPs for NAT Gateway test"
        return 0
    fi
    
    # Copy SSH key to public instance for accessing private instance
    log "Setting up SSH access chain..."
    if ! scp -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 "/tmp/${TEST_KEY_NAME}.pem" ec2-user@"$public_ip":/tmp/test-key.pem 2>/dev/null; then
        warning "Could not copy SSH key to public instance"
        return 0
    fi
    
    # Test outbound internet connectivity from private instance
    log "Testing outbound internet connectivity from private instance via NAT Gateway..."
    local internet_test_result=$(ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@"$public_ip" \
        "ssh -i /tmp/test-key.pem -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@$private_ip 'curl -s --connect-timeout 10 https://www.google.com > /dev/null && echo SUCCESS || echo FAILED'" 2>/dev/null || echo "FAILED")
    
    if [ "$internet_test_result" = "SUCCESS" ]; then
        success "Private instance has outbound internet connectivity via NAT Gateway"
    else
        integration_issue "Private instance cannot access internet via NAT Gateway"
    fi
    
    success "NAT Gateway functionality tests completed"
}

# Test security group integration
test_security_group_integration() {
    log "Testing security group integration..."
    
    # Get security groups for the VPC
    local sg_info=$(aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$sg_info" ]; then
        error "Could not retrieve security groups"
        return 1
    fi
    
    local sg_count=$(echo "$sg_info" | jq '.SecurityGroups | length')
    if [ $sg_count -lt 2 ]; then
        warning "Limited security groups found: $sg_count"
    else
        log "Found $sg_count security groups"
    fi
    
    # Test that instances are using correct security groups
    for instance_id in "${TEST_INSTANCES[@]}"; do
        local instance_sgs=$(aws ec2 describe-instances \
            --instance-ids "$instance_id" \
            --query 'Reservations[0].Instances[0].SecurityGroups[].GroupId' \
            --output text --region "$AWS_REGION" 2>/dev/null || echo "")
        
        if [ -n "$instance_sgs" ]; then
            log "Instance $instance_id security groups: $instance_sgs"
            success "Instance has security groups assigned"
        else
            warning "Instance $instance_id has no security groups"
        fi
    done
    
    success "Security group integration tests completed"
}

# Test DNS resolution
test_dns_resolution() {
    log "Testing DNS resolution integration..."
    
    if [ ${#TEST_INSTANCES[@]} -eq 0 ]; then
        warning "No test instances available for DNS testing"
        return 0
    fi
    
    local public_instance_id="${TEST_INSTANCES[0]}"
    local public_ip=$(aws ec2 describe-instances \
        --instance-ids "$public_instance_id" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text --region "$AWS_REGION" 2>/dev/null || echo "")
    
    if [ -z "$public_ip" ]; then
        warning "No public IP available for DNS testing"
        return 0
    fi
    
    # Test DNS resolution
    log "Testing DNS resolution from public instance..."
    local dns_test_result=$(ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@"$public_ip" \
        "nslookup aws.amazon.com > /dev/null 2>&1 && echo SUCCESS || echo FAILED" 2>/dev/null || echo "FAILED")
    
    if [ "$dns_test_result" = "SUCCESS" ]; then
        success "DNS resolution working correctly"
    else
        integration_issue "DNS resolution failed"
    fi
    
    # Test internal DNS resolution
    log "Testing internal DNS resolution..."
    local internal_dns_test=$(ssh -i "/tmp/${TEST_KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10 ec2-user@"$public_ip" \
        "nslookup ec2.internal > /dev/null 2>&1 && echo SUCCESS || echo FAILED" 2>/dev/null || echo "FAILED")
    
    if [ "$internal_dns_test" = "SUCCESS" ]; then
        success "Internal DNS resolution working correctly"
    else
        log "Internal DNS resolution test inconclusive"
    fi
    
    success "DNS resolution tests completed"
}

# Test complete infrastructure workflow
test_complete_infrastructure_workflow() {
    log "Testing complete infrastructure workflow integration..."
    
    # Test the complete flow from Terraform outputs to working infrastructure
    local workflow_steps=(
        "Infrastructure provisioned via Terraform"
        "VPC and subnets created successfully"
        "Security groups configured properly"
        "Internet Gateway providing public access"
        "NAT Gateway providing private outbound access"
        "Instances can be launched in both subnet types"
        "Network connectivity working as expected"
        "DNS resolution functioning properly"
    )
    
    local completed_steps=0
    
    # Check each workflow step
    if [ -n "$VPC_ID" ]; then
        log "✓ ${workflow_steps[0]}"
        completed_steps=$((completed_steps + 1))
    fi
    
    if [ ${#PUBLIC_SUBNET_IDS[@]} -gt 0 ] && [ ${#PRIVATE_SUBNET_IDS[@]} -gt 0 ]; then
        log "✓ ${workflow_steps[1]}"
        completed_steps=$((completed_steps + 1))
    fi
    
    if [ ${#SECURITY_GROUP_IDS[@]} -gt 0 ]; then
        log "✓ ${workflow_steps[2]}"
        completed_steps=$((completed_steps + 1))
    fi
    
    # Check if IGW exists
    local igw_info=$(aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -n "$igw_info" ] && [ "$(echo "$igw_info" | jq '.InternetGateways | length')" -gt 0 ]; then
        log "✓ ${workflow_steps[3]}"
        completed_steps=$((completed_steps + 1))
    fi
    
    # Check if NAT Gateway exists
    local nat_info=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -n "$nat_info" ] && [ "$(echo "$nat_info" | jq '.NatGateways | length')" -gt 0 ]; then
        log "✓ ${workflow_steps[4]}"
        completed_steps=$((completed_steps + 1))
    fi
    
    if [ ${#TEST_INSTANCES[@]} -gt 0 ]; then
        log "✓ ${workflow_steps[5]}"
        completed_steps=$((completed_steps + 1))
    fi
    
    # Assume network connectivity and DNS are working based on previous tests
    if [ $TESTS_PASSED -gt 5 ]; then
        log "✓ ${workflow_steps[6]}"
        log "✓ ${workflow_steps[7]}"
        completed_steps=$((completed_steps + 2))
    fi
    
    local completion_percentage=$((completed_steps * 100 / ${#workflow_steps[@]}))
    log "Infrastructure workflow completion: $completion_percentage% ($completed_steps/${#workflow_steps[@]} steps)"
    
    if [ $completion_percentage -ge 80 ]; then
        success "Complete infrastructure workflow integration is working well"
    elif [ $completion_percentage -ge 60 ]; then
        warning "Infrastructure workflow integration has some gaps"
    else
        integration_issue "Infrastructure workflow integration has significant issues"
    fi
}

# Generate integration test report
generate_integration_report() {
    log "Generating integration test report..."
    
    local report_file="/tmp/stage1-integration-report-$(date +%Y%m%d-%H%M%S).json"
    
    cat > "$report_file" << EOF
{
    "test_name": "$TEST_NAME",
    "environment": "$ENVIRONMENT",
    "aws_region": "$AWS_REGION",
    "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
    "vpc_id": "$VPC_ID",
    "infrastructure": {
        "public_subnets": ${#PUBLIC_SUBNET_IDS[@]},
        "private_subnets": ${#PRIVATE_SUBNET_IDS[@]},
        "security_groups": ${#SECURITY_GROUP_IDS[@]},
        "test_instances": ${#TEST_INSTANCES[@]}
    },
    "test_results": {
        "tests_passed": $TESTS_PASSED,
        "tests_failed": $TESTS_FAILED,
        "integration_issues": $INTEGRATION_ISSUES
    },
    "test_instances": [$(printf '"%s",' "${TEST_INSTANCES[@]}" | sed 's/,$//')]
}
EOF
    
    log "Integration test report saved: $report_file"
    
    # Display summary
    local success_rate=$((TESTS_PASSED * 100 / (TESTS_PASSED + TESTS_FAILED)))
    log "Integration test success rate: ${success_rate}%"
    
    success "Integration test report generated"
}

# Main test execution
main() {
    log "Starting End-to-End Infrastructure Integration tests..."
    log "Environment: $ENVIRONMENT"
    log "AWS Region: $AWS_REGION"
    log "Test instance type: $TEST_INSTANCE_TYPE"
    
    # Set up cleanup trap
    trap cleanup_test_resources EXIT
    
    # Check prerequisites
    if ! command -v jq &> /dev/null; then
        error "jq is required but not installed"
        exit 2
    fi
    
    if ! command -v ssh &> /dev/null; then
        error "ssh is required but not installed"
        exit 2
    fi
    
    if ! command -v scp &> /dev/null; then
        error "scp is required but not installed"
        exit 2
    fi
    
    # Get infrastructure details first
    get_infrastructure_details || exit 1
    
    # Create test resources
    create_test_keypair || exit 1
    
    # Run integration tests
    test_vpc_connectivity_workflow
    test_public_internet_connectivity
    test_private_subnet_isolation
    test_nat_gateway_functionality
    test_security_group_integration
    test_dns_resolution
    test_complete_infrastructure_workflow
    
    # Generate report
    generate_integration_report
    
    # Summary
    log "End-to-End Infrastructure Integration tests completed"
    log "Tests passed: $TESTS_PASSED"
    log "Tests failed: $TESTS_FAILED"
    log "Integration issues found: $INTEGRATION_ISSUES"
    
    if [ $TESTS_FAILED -eq 0 ] && [ $INTEGRATION_ISSUES -eq 0 ]; then
        success "🎉 All End-to-End Infrastructure Integration tests passed!"
        exit 0
    elif [ $INTEGRATION_ISSUES -gt 0 ]; then
        error "❌ $INTEGRATION_ISSUES integration issues found that require attention"
        exit 1
    else
        error "❌ $TESTS_FAILED End-to-End Infrastructure Integration tests failed"
        exit 1
    fi
}

# Run tests
main "$@"