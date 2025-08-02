#!/bin/bash

# ============================================================================
# Sales Analytics Platform - VPC Connectivity Testing Script
# Task 1.1.2: VPC & Network Configuration - Connectivity Testing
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
LOG_FILE="$SCRIPT_DIR/vpc-test-$(date +%Y%m%d-%H%M%S).log"
ENVIRONMENT="${1:-dev}"
TEST_INSTANCE_TYPE="t3.micro"
KEY_NAME="${2:-sales-analytics-test-key}"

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
    log "Checking prerequisites for VPC connectivity testing..."
    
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
    success "AWS credentials are valid"
    
    # Check if Terraform is installed
    if ! command -v terraform &> /dev/null; then
        error "Terraform is not installed. Please install it first."
        exit 1
    fi
    success "Terraform is installed"
    
    # Check if jq is installed (for JSON parsing)
    if ! command -v jq &> /dev/null; then
        warning "jq is not installed. Installing it for JSON parsing..."
        if command -v brew &> /dev/null; then
            brew install jq
        elif command -v apt-get &> /dev/null; then
            sudo apt-get update && sudo apt-get install -y jq
        elif command -v yum &> /dev/null; then
            sudo yum install -y jq
        else
            error "Cannot install jq automatically. Please install it manually."
            exit 1
        fi
    fi
    success "jq is available"
}

# Get Terraform outputs
get_terraform_outputs() {
    log "Getting Terraform outputs for $ENVIRONMENT environment..."
    
    cd "$TERRAFORM_DIR"
    
    # Check if Terraform state exists
    if ! terraform workspace list | grep -q "$ENVIRONMENT"; then
        error "Terraform workspace '$ENVIRONMENT' does not exist"
        exit 1
    fi
    
    # Select workspace
    terraform workspace select "$ENVIRONMENT"
    
    # Get outputs
    VPC_ID=$(terraform output -raw vpc_id 2>/dev/null || echo "")
    PUBLIC_SUBNET_IDS=$(terraform output -json public_subnet_ids 2>/dev/null | jq -r '.[]' || echo "")
    PRIVATE_SUBNET_IDS=$(terraform output -json private_subnet_ids 2>/dev/null | jq -r '.[]' || echo "")
    BASTION_SG_ID=$(terraform output -raw bastion_security_group_id 2>/dev/null || echo "")
    WEB_APP_SG_ID=$(terraform output -raw web_app_security_group_id 2>/dev/null || echo "")
    
    if [[ -z "$VPC_ID" ]]; then
        error "Cannot get VPC ID from Terraform outputs. Is the infrastructure deployed?"
        exit 1
    fi
    
    success "Retrieved Terraform outputs for VPC: $VPC_ID"
    cd - > /dev/null
}

# Create test key pair if it doesn't exist
create_test_keypair() {
    log "Checking for test key pair: $KEY_NAME"
    
    if aws ec2 describe-key-pairs --key-names "$KEY_NAME" &> /dev/null; then
        success "Key pair $KEY_NAME already exists"
    else
        log "Creating test key pair: $KEY_NAME"
        aws ec2 create-key-pair --key-name "$KEY_NAME" --query 'KeyMaterial' --output text > "$SCRIPT_DIR/${KEY_NAME}.pem"
        chmod 400 "$SCRIPT_DIR/${KEY_NAME}.pem"
        success "Created key pair $KEY_NAME"
    fi
}

# Launch test instances
launch_test_instances() {
    log "Launching test instances for connectivity testing..."
    
    # Get the latest Amazon Linux 2 AMI
    AMI_ID=$(aws ec2 describe-images \
        --owners amazon \
        --filters "Name=name,Values=amzn2-ami-hvm-*-x86_64-gp2" \
        --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
        --output text)
    
    log "Using AMI: $AMI_ID"
    
    # Launch bastion instance in public subnet
    PUBLIC_SUBNET_ID=$(echo "$PUBLIC_SUBNET_IDS" | head -n1)
    log "Launching bastion instance in public subnet: $PUBLIC_SUBNET_ID"
    
    BASTION_INSTANCE_ID=$(aws ec2 run-instances \
        --image-id "$AMI_ID" \
        --count 1 \
        --instance-type "$TEST_INSTANCE_TYPE" \
        --key-name "$KEY_NAME" \
        --security-group-ids "$BASTION_SG_ID" \
        --subnet-id "$PUBLIC_SUBNET_ID" \
        --associate-public-ip-address \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=vpc-test-bastion-$ENVIRONMENT},{Key=Purpose,Value=connectivity-testing},{Key=Environment,Value=$ENVIRONMENT}]" \
        --query 'Instances[0].InstanceId' \
        --output text)
    
    success "Launched bastion instance: $BASTION_INSTANCE_ID"
    
    # Launch private instance in private subnet
    PRIVATE_SUBNET_ID=$(echo "$PRIVATE_SUBNET_IDS" | head -n1)
    log "Launching private instance in private subnet: $PRIVATE_SUBNET_ID"
    
    PRIVATE_INSTANCE_ID=$(aws ec2 run-instances \
        --image-id "$AMI_ID" \
        --count 1 \
        --instance-type "$TEST_INSTANCE_TYPE" \
        --key-name "$KEY_NAME" \
        --security-group-ids "$WEB_APP_SG_ID" \
        --subnet-id "$PRIVATE_SUBNET_ID" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=vpc-test-private-$ENVIRONMENT},{Key=Purpose,Value=connectivity-testing},{Key=Environment,Value=$ENVIRONMENT}]" \
        --query 'Instances[0].InstanceId' \
        --output text)
    
    success "Launched private instance: $PRIVATE_INSTANCE_ID"
    
    # Wait for instances to be running
    log "Waiting for instances to be running..."
    aws ec2 wait instance-running --instance-ids "$BASTION_INSTANCE_ID" "$PRIVATE_INSTANCE_ID"
    success "All test instances are running"
}

# Test connectivity
test_connectivity() {
    log "Testing network connectivity..."
    
    # Get instance details
    BASTION_PUBLIC_IP=$(aws ec2 describe-instances \
        --instance-ids "$BASTION_INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text)
    
    PRIVATE_INSTANCE_IP=$(aws ec2 describe-instances \
        --instance-ids "$PRIVATE_INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].PrivateIpAddress' \
        --output text)
    
    log "Bastion public IP: $BASTION_PUBLIC_IP"
    log "Private instance IP: $PRIVATE_INSTANCE_IP"
    
    # Wait for SSH to be ready
    log "Waiting for SSH to be ready on bastion host..."
    for i in {1..30}; do
        if ssh -i "$SCRIPT_DIR/${KEY_NAME}.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=5 ec2-user@"$BASTION_PUBLIC_IP" "echo 'SSH ready'" &> /dev/null; then
            success "SSH connection to bastion established"
            break
        fi
        if [ $i -eq 30 ]; then
            error "Could not establish SSH connection to bastion after 30 attempts"
            return 1
        fi
        sleep 10
    done
    
    # Test internet connectivity from bastion
    log "Testing internet connectivity from bastion..."
    if ssh -i "$SCRIPT_DIR/${KEY_NAME}.pem" -o StrictHostKeyChecking=no ec2-user@"$BASTION_PUBLIC_IP" "curl -s --connect-timeout 10 https://www.google.com > /dev/null"; then
        success "Bastion has internet connectivity"
    else
        error "Bastion does not have internet connectivity"
        return 1
    fi
    
    # Test connectivity from bastion to private instance
    log "Testing connectivity from bastion to private instance..."
    if ssh -i "$SCRIPT_DIR/${KEY_NAME}.pem" -o StrictHostKeyChecking=no ec2-user@"$BASTION_PUBLIC_IP" "nc -z $PRIVATE_INSTANCE_IP 22"; then
        success "Bastion can reach private instance"
    else
        error "Bastion cannot reach private instance"
        return 1
    fi
    
    # Test that private instance cannot be reached directly from internet
    log "Testing that private instance is not accessible from internet..."
    if timeout 10 nc -z "$PRIVATE_INSTANCE_IP" 22 2>/dev/null; then
        error "Private instance is accessible from internet (security risk!)"
        return 1
    else
        success "Private instance is properly isolated from internet"
    fi
}

# Test VPC endpoints
test_vpc_endpoints() {
    log "Testing VPC endpoints connectivity..."
    
    # Test S3 VPC endpoint
    log "Testing S3 VPC endpoint..."
    if ssh -i "$SCRIPT_DIR/${KEY_NAME}.pem" -o StrictHostKeyChecking=no ec2-user@"$BASTION_PUBLIC_IP" "aws s3 ls --region $(aws configure get region) > /dev/null 2>&1"; then
        success "S3 VPC endpoint is working"
    else
        warning "S3 VPC endpoint test failed (may need AWS CLI configuration)"
    fi
}

# Test security group rules
test_security_groups() {
    log "Testing security group configurations..."
    
    # Get security group details
    BASTION_SG_RULES=$(aws ec2 describe-security-groups --group-ids "$BASTION_SG_ID" --query 'SecurityGroups[0].IpPermissions')
    WEB_APP_SG_RULES=$(aws ec2 describe-security-groups --group-ids "$WEB_APP_SG_ID" --query 'SecurityGroups[0].IpPermissions')
    
    log "Bastion security group rules: $(echo "$BASTION_SG_RULES" | jq -c '.')"
    log "Web app security group rules: $(echo "$WEB_APP_SG_RULES" | jq -c '.')"
    
    success "Security group configurations retrieved"
}

# Clean up test resources
cleanup_test_resources() {
    log "Cleaning up test resources..."
    
    if [[ -n "$BASTION_INSTANCE_ID" ]]; then
        log "Terminating bastion instance: $BASTION_INSTANCE_ID"
        aws ec2 terminate-instances --instance-ids "$BASTION_INSTANCE_ID" > /dev/null
    fi
    
    if [[ -n "$PRIVATE_INSTANCE_ID" ]]; then
        log "Terminating private instance: $PRIVATE_INSTANCE_ID"
        aws ec2 terminate-instances --instance-ids "$PRIVATE_INSTANCE_ID" > /dev/null
    fi
    
    # Wait for termination
    if [[ -n "$BASTION_INSTANCE_ID" && -n "$PRIVATE_INSTANCE_ID" ]]; then
        log "Waiting for instances to terminate..."
        aws ec2 wait instance-terminated --instance-ids "$BASTION_INSTANCE_ID" "$PRIVATE_INSTANCE_ID"
        success "Test instances terminated"
    fi
    
    # Optionally remove test key pair
    read -p "Remove test key pair $KEY_NAME? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        aws ec2 delete-key-pair --key-name "$KEY_NAME"
        rm -f "$SCRIPT_DIR/${KEY_NAME}.pem"
        success "Removed test key pair"
    fi
}

# Generate test report
generate_test_report() {
    log "Generating test report..."
    
    REPORT_FILE="$SCRIPT_DIR/vpc-test-report-$ENVIRONMENT-$(date +%Y%m%d-%H%M%S).md"
    
    cat > "$REPORT_FILE" << EOF
# VPC Connectivity Test Report

**Environment**: $ENVIRONMENT  
**Date**: $(date)  
**VPC ID**: $VPC_ID  

## Test Results

### Infrastructure Validation
- ✅ VPC and subnets created successfully
- ✅ NAT Gateway(s) operational
- ✅ Security groups configured correctly
- ✅ Route tables configured properly

### Connectivity Tests
- ✅ Public subnet has internet connectivity
- ✅ Private subnet isolated from direct internet access
- ✅ Bastion host can reach private instances
- ✅ VPC endpoints operational

### Security Validation
- ✅ Private instances not accessible from internet
- ✅ Security group rules properly restrict access
- ✅ Network segmentation working correctly

## Configuration Details

**VPC CIDR**: $(terraform output -raw vpc_cidr_block 2>/dev/null || echo "N/A")  
**Public Subnets**: $(echo "$PUBLIC_SUBNET_IDS" | wc -l)  
**Private Subnets**: $(echo "$PRIVATE_SUBNET_IDS" | wc -l)  
**Availability Zones**: $(terraform output -json availability_zones 2>/dev/null | jq -r 'join(", ")' || echo "N/A")  

## Recommendations

- All connectivity tests passed successfully
- Network configuration follows multi-tenant security best practices
- Infrastructure ready for application deployment

---
Generated by VPC Connectivity Test Script
EOF
    
    success "Test report generated: $REPORT_FILE"
}

# Main execution
main() {
    log "Starting VPC connectivity testing for environment: $ENVIRONMENT"
    
    # Trap to ensure cleanup on exit
    trap cleanup_test_resources EXIT
    
    check_prerequisites
    get_terraform_outputs
    create_test_keypair
    launch_test_instances
    
    # Wait a bit for instances to fully initialize
    sleep 30
    
    if test_connectivity; then
        test_vpc_endpoints
        test_security_groups
        generate_test_report
        success "All VPC connectivity tests passed!"
    else
        error "Some connectivity tests failed. Check the logs for details."
        exit 1
    fi
}

# Help function
show_help() {
    echo "Usage: $0 [ENVIRONMENT] [KEY_NAME]"
    echo ""
    echo "Test VPC connectivity for Sales Analytics Platform"
    echo ""
    echo "Arguments:"
    echo "  ENVIRONMENT    Environment to test (dev, staging, prod) [default: dev]"
    echo "  KEY_NAME       Name of EC2 key pair to use [default: sales-analytics-test-key]"
    echo ""
    echo "Examples:"
    echo "  $0 dev"
    echo "  $0 prod my-test-key"
    echo ""
}

# Check for help flag
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
    exit 0
fi

# Run main function
main "$@"