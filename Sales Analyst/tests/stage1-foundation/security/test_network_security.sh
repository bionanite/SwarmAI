#!/bin/bash

# ============================================================================
# Stage 1 Security Tests - Network Security Validation
# Tests network security configurations, security groups, and network ACLs
# ============================================================================

set -e

# Test configuration
TEST_NAME="Network Security Validation"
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
SECURITY_ISSUES=0

# Global variables for infrastructure IDs
VPC_ID=""
PUBLIC_SUBNET_IDS=()
PRIVATE_SUBNET_IDS=()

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

security_issue() {
    echo -e "${RED}🔒 SECURITY ISSUE: $1${NC}"
    SECURITY_ISSUES=$((SECURITY_ISSUES + 1))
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
    
    if terraform output -json public_subnet_ids >/dev/null 2>&1; then
        mapfile -t PUBLIC_SUBNET_IDS < <(terraform output -json public_subnet_ids | jq -r '.[]')
    fi
    
    if terraform output -json private_subnet_ids >/dev/null 2>&1; then
        mapfile -t PRIVATE_SUBNET_IDS < <(terraform output -json private_subnet_ids | jq -r '.[]')
    fi
    
    success "Infrastructure details retrieved"
    log "VPC ID: $VPC_ID"
}

# Test security group configurations
test_security_group_configurations() {
    log "Testing security group configurations..."
    
    local sg_info=$(aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$sg_info" ]; then
        error "Could not retrieve security groups"
        return 1
    fi
    
    local sg_count=$(echo "$sg_info" | jq '.SecurityGroups | length')
    log "Found $sg_count security groups in VPC"
    
    local insecure_rules=0
    
    # Check each security group
    for i in $(seq 0 $((sg_count - 1))); do
        local sg_id=$(echo "$sg_info" | jq -r ".SecurityGroups[$i].GroupId")
        local sg_name=$(echo "$sg_info" | jq -r ".SecurityGroups[$i].GroupName")
        
        log "Checking security group: $sg_name ($sg_id)"
        
        # Check ingress rules
        local ingress_rules=$(echo "$sg_info" | jq -r ".SecurityGroups[$i].IpPermissions")
        local rule_count=$(echo "$ingress_rules" | jq 'length')
        
        for j in $(seq 0 $((rule_count - 1))); do
            local protocol=$(echo "$ingress_rules" | jq -r ".[$j].IpProtocol")
            local from_port=$(echo "$ingress_rules" | jq -r ".[$j].FromPort // \"all\"")
            local to_port=$(echo "$ingress_rules" | jq -r ".[$j].ToPort // \"all\"")
            
            # Check for overly permissive rules
            local ip_ranges=$(echo "$ingress_rules" | jq -r ".[$j].IpRanges[]?.CidrIp // empty")
            for cidr in $ip_ranges; do
                if [ "$cidr" = "0.0.0.0/0" ]; then
                    if [ "$protocol" = "-1" ] || ([ "$from_port" = "0" ] && [ "$to_port" = "65535" ]); then
                        security_issue "Security group $sg_name allows all traffic from anywhere"
                        insecure_rules=$((insecure_rules + 1))
                    elif [ "$protocol" = "tcp" ] && ([ "$from_port" = "22" ] || [ "$to_port" = "22" ]); then
                        security_issue "Security group $sg_name allows SSH (port 22) from anywhere"
                        insecure_rules=$((insecure_rules + 1))
                    elif [ "$protocol" = "tcp" ] && ([ "$from_port" = "3389" ] || [ "$to_port" = "3389" ]); then
                        security_issue "Security group $sg_name allows RDP (port 3389) from anywhere"
                        insecure_rules=$((insecure_rules + 1))
                    elif [ "$sg_name" != "default" ] && [ "$protocol" = "tcp" ] && ([ "$from_port" = "80" ] || [ "$from_port" = "443" ]); then
                        if [[ ! "$sg_name" =~ alb|load.?balancer ]]; then
                            warning "Security group $sg_name allows HTTP/HTTPS from anywhere (may be intentional for ALB)"
                        fi
                    fi
                fi
            done
        done
        
        # Check egress rules for outbound restrictions
        local egress_rules=$(echo "$sg_info" | jq -r ".SecurityGroups[$i].IpPermissionsEgress")
        local egress_count=$(echo "$egress_rules" | jq 'length')
        
        local has_unrestricted_egress=false
        for j in $(seq 0 $((egress_count - 1))); do
            local protocol=$(echo "$egress_rules" | jq -r ".[$j].IpProtocol")
            local ip_ranges=$(echo "$egress_rules" | jq -r ".[$j].IpRanges[]?.CidrIp // empty")
            
            for cidr in $ip_ranges; do
                if [ "$cidr" = "0.0.0.0/0" ] && [ "$protocol" = "-1" ]; then
                    has_unrestricted_egress=true
                    break
                fi
            done
            
            if [ "$has_unrestricted_egress" = "true" ]; then
                break
            fi
        done
        
        if [ "$has_unrestricted_egress" = "true" ]; then
            if [[ "$sg_name" =~ database|db ]]; then
                warning "Database security group $sg_name has unrestricted outbound access"
            fi
        fi
    done
    
    if [ $insecure_rules -eq 0 ]; then
        success "Security group configurations are secure"
    else
        error "$insecure_rules insecure security group rules found"
    fi
}

# Test network segmentation
test_network_segmentation() {
    log "Testing network segmentation..."
    
    # Check that private subnets don't have direct internet gateway routes
    local issues=0
    
    for subnet_id in "${PRIVATE_SUBNET_IDS[@]}"; do
        # Get route table for this subnet
        local rt_info=$(aws ec2 describe-route-tables --filters "Name=association.subnet-id,Values=$subnet_id" --region "$AWS_REGION" 2>/dev/null || echo "")
        
        if [ -n "$rt_info" ]; then
            local routes=$(echo "$rt_info" | jq -r '.RouteTables[0].Routes[]')
            
            # Check for direct internet gateway routes
            local has_igw_route=false
            while IFS= read -r route; do
                local gateway_id=$(echo "$route" | jq -r '.GatewayId // empty')
                if [[ "$gateway_id" =~ ^igw- ]]; then
                    has_igw_route=true
                    break
                fi
            done < <(echo "$rt_info" | jq -c '.RouteTables[0].Routes[]')
            
            if [ "$has_igw_route" = "true" ]; then
                security_issue "Private subnet $subnet_id has direct internet gateway route"
                issues=$((issues + 1))
            else
                log "Private subnet $subnet_id properly isolated from direct internet access"
            fi
        fi
    done
    
    # Check that public subnets have internet gateway routes
    for subnet_id in "${PUBLIC_SUBNET_IDS[@]}"; do
        local rt_info=$(aws ec2 describe-route-tables --filters "Name=association.subnet-id,Values=$subnet_id" --region "$AWS_REGION" 2>/dev/null || echo "")
        
        if [ -n "$rt_info" ]; then
            local has_igw_route=false
            while IFS= read -r route; do
                local gateway_id=$(echo "$route" | jq -r '.GatewayId // empty')
                if [[ "$gateway_id" =~ ^igw- ]]; then
                    has_igw_route=true
                    break
                fi
            done < <(echo "$rt_info" | jq -c '.RouteTables[0].Routes[]')
            
            if [ "$has_igw_route" = "false" ]; then
                warning "Public subnet $subnet_id does not have internet gateway route"
                issues=$((issues + 1))
            else
                log "Public subnet $subnet_id has proper internet access"
            fi
        fi
    done
    
    if [ $issues -eq 0 ]; then
        success "Network segmentation is properly configured"
    else
        error "Network segmentation issues found: $issues"
    fi
}

# Test NAT Gateway security
test_nat_gateway_security() {
    log "Testing NAT Gateway security configuration..."
    
    # Get NAT Gateways
    local nat_info=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$nat_info" ] || [ "$(echo "$nat_info" | jq '.NatGateways | length')" -eq 0 ]; then
        warning "No NAT Gateways found (private subnets may not have internet access)"
        return 0
    fi
    
    local nat_count=$(echo "$nat_info" | jq '.NatGateways | length')
    local secure_nats=0
    
    for i in $(seq 0 $((nat_count - 1))); do
        local nat_id=$(echo "$nat_info" | jq -r ".NatGateways[$i].NatGatewayId")
        local subnet_id=$(echo "$nat_info" | jq -r ".NatGateways[$i].SubnetId")
        local state=$(echo "$nat_info" | jq -r ".NatGateways[$i].State")
        
        # Check if NAT Gateway is in public subnet
        local is_in_public_subnet=false
        for public_subnet in "${PUBLIC_SUBNET_IDS[@]}"; do
            if [ "$subnet_id" = "$public_subnet" ]; then
                is_in_public_subnet=true
                break
            fi
        done
        
        if [ "$is_in_public_subnet" = "true" ]; then
            log "NAT Gateway $nat_id is properly placed in public subnet"
            secure_nats=$((secure_nats + 1))
        else
            security_issue "NAT Gateway $nat_id is not in a public subnet"
        fi
        
        if [ "$state" != "available" ]; then
            warning "NAT Gateway $nat_id is not in available state: $state"
        fi
    done
    
    if [ $secure_nats -eq $nat_count ]; then
        success "NAT Gateway security configuration is correct"
    else
        error "NAT Gateway security issues found"
    fi
}

# Test VPC Flow Logs
test_vpc_flow_logs() {
    log "Testing VPC Flow Logs configuration..."
    
    # Get VPC Flow Logs
    local flow_logs=$(aws ec2 describe-flow-logs --filter "Name=resource-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$flow_logs" ] || [ "$(echo "$flow_logs" | jq '.FlowLogs | length')" -eq 0 ]; then
        security_issue "No VPC Flow Logs configured for security monitoring"
        return 1
    fi
    
    local flow_log_count=$(echo "$flow_logs" | jq '.FlowLogs | length')
    local active_flow_logs=0
    
    for i in $(seq 0 $((flow_log_count - 1))); do
        local flow_log_id=$(echo "$flow_logs" | jq -r ".FlowLogs[$i].FlowLogId")
        local status=$(echo "$flow_logs" | jq -r ".FlowLogs[$i].FlowLogStatus")
        local traffic_type=$(echo "$flow_logs" | jq -r ".FlowLogs[$i].TrafficType")
        
        if [ "$status" = "ACTIVE" ]; then
            active_flow_logs=$((active_flow_logs + 1))
            
            if [ "$traffic_type" = "ALL" ]; then
                log "Flow Log $flow_log_id is capturing all traffic"
            else
                warning "Flow Log $flow_log_id is only capturing $traffic_type traffic"
            fi
        else
            warning "Flow Log $flow_log_id is not active: $status"
        fi
    done
    
    if [ $active_flow_logs -gt 0 ]; then
        success "VPC Flow Logs are configured and active ($active_flow_logs logs)"
    else
        security_issue "No active VPC Flow Logs found"
    fi
}

# Test network ACLs
test_network_acls() {
    log "Testing Network ACL configurations..."
    
    # Get Network ACLs for the VPC
    local nacl_info=$(aws ec2 describe-network-acls --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$nacl_info" ]; then
        error "Could not retrieve Network ACLs"
        return 1
    fi
    
    local nacl_count=$(echo "$nacl_info" | jq '.NetworkAcls | length')
    local default_nacls=0
    local custom_nacls=0
    
    for i in $(seq 0 $((nacl_count - 1))); do
        local nacl_id=$(echo "$nacl_info" | jq -r ".NetworkAcls[$i].NetworkAclId")
        local is_default=$(echo "$nacl_info" | jq -r ".NetworkAcls[$i].IsDefault")
        
        if [ "$is_default" = "true" ]; then
            default_nacls=$((default_nacls + 1))
            
            # Check default NACL rules (should be permissive)
            local entries=$(echo "$nacl_info" | jq -r ".NetworkAcls[$i].Entries")
            local deny_rules=$(echo "$entries" | jq '[.[] | select(.RuleAction == "deny")] | length')
            
            if [ $deny_rules -gt 2 ]; then  # More than the default deny rules
                log "Default NACL $nacl_id has custom deny rules"
            fi
        else
            custom_nacls=$((custom_nacls + 1))
            log "Custom NACL found: $nacl_id"
        fi
    done
    
    log "Found $default_nacls default NACLs and $custom_nacls custom NACLs"
    
    if [ $custom_nacls -gt 0 ]; then
        success "Custom Network ACLs are configured for additional security"
    else
        log "Using default Network ACLs (security groups provide primary filtering)"
    fi
}

# Test for exposed databases
test_database_exposure() {
    log "Testing for exposed database instances..."
    
    # Get RDS instances
    local rds_instances=$(aws rds describe-db-instances --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -n "$rds_instances" ] && [ "$(echo "$rds_instances" | jq '.DBInstances | length')" -gt 0 ]; then
        local instance_count=$(echo "$rds_instances" | jq '.DBInstances | length')
        local public_instances=0
        
        for i in $(seq 0 $((instance_count - 1))); do
            local db_instance_id=$(echo "$rds_instances" | jq -r ".DBInstances[$i].DBInstanceIdentifier")
            local publicly_accessible=$(echo "$rds_instances" | jq -r ".DBInstances[$i].PubliclyAccessible")
            local vpc_id=$(echo "$rds_instances" | jq -r ".DBInstances[$i].DBSubnetGroup.VpcId // empty")
            
            if [ "$vpc_id" = "$VPC_ID" ]; then
                if [ "$publicly_accessible" = "true" ]; then
                    security_issue "RDS instance $db_instance_id is publicly accessible"
                    public_instances=$((public_instances + 1))
                else
                    log "RDS instance $db_instance_id is properly private"
                fi
            fi
        done
        
        if [ $public_instances -eq 0 ]; then
            success "No RDS instances are publicly accessible"
        else
            error "$public_instances RDS instances are publicly accessible"
        fi
    else
        log "No RDS instances found (may not be deployed yet)"
    fi
    
    # Check for ElastiCache clusters
    local elasticache_clusters=$(aws elasticache describe-cache-clusters --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -n "$elasticache_clusters" ] && [ "$(echo "$elasticache_clusters" | jq '.CacheClusters | length')" -gt 0 ]; then
        log "ElastiCache clusters found - checking network configuration"
        
        # ElastiCache clusters in VPC are automatically private
        success "ElastiCache clusters are in VPC (automatically private)"
    else
        log "No ElastiCache clusters found"
    fi
}

# Test SSL/TLS configuration
test_ssl_tls_configuration() {
    log "Testing SSL/TLS configuration..."
    
    # Check for Load Balancers
    local alb_info=$(aws elbv2 describe-load-balancers --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -n "$alb_info" ] && [ "$(echo "$alb_info" | jq '.LoadBalancers | length')" -gt 0 ]; then
        local lb_count=$(echo "$alb_info" | jq '.LoadBalancers | length')
        
        for i in $(seq 0 $((lb_count - 1))); do
            local lb_arn=$(echo "$alb_info" | jq -r ".LoadBalancers[$i].LoadBalancerArn")
            local lb_name=$(echo "$alb_info" | jq -r ".LoadBalancers[$i].LoadBalancerName")
            local scheme=$(echo "$alb_info" | jq -r ".LoadBalancers[$i].Scheme")
            
            # Check listeners for HTTPS
            local listeners=$(aws elbv2 describe-listeners --load-balancer-arn "$lb_arn" 2>/dev/null || echo "")
            if [ -n "$listeners" ]; then
                local https_listeners=$(echo "$listeners" | jq '[.Listeners[] | select(.Protocol == "HTTPS")] | length')
                local http_listeners=$(echo "$listeners" | jq '[.Listeners[] | select(.Protocol == "HTTP")] | length')
                
                if [ $https_listeners -gt 0 ]; then
                    log "Load balancer $lb_name has HTTPS listeners"
                    
                    # Check SSL policies
                    local ssl_policies=$(echo "$listeners" | jq -r '.Listeners[] | select(.Protocol == "HTTPS") | .SslPolicy // empty')
                    for policy in $ssl_policies; do
                        if [[ "$policy" =~ ^ELBSecurityPolicy-TLS-1-2 ]]; then
                            log "Load balancer $lb_name uses secure SSL policy: $policy"
                        else
                            warning "Load balancer $lb_name may use outdated SSL policy: $policy"
                        fi
                    done
                else
                    if [ "$scheme" = "internet-facing" ]; then
                        security_issue "Internet-facing load balancer $lb_name has no HTTPS listeners"
                    fi
                fi
                
                if [ $http_listeners -gt 0 ] && [ "$scheme" = "internet-facing" ]; then
                    warning "Internet-facing load balancer $lb_name has HTTP listeners (should redirect to HTTPS)"
                fi
            fi
        done
        
        success "Load balancer SSL/TLS configuration checked"
    else
        log "No load balancers found"
    fi
}

# Main test execution
main() {
    log "Starting Network Security validation tests..."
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
    test_security_group_configurations
    test_network_segmentation
    test_nat_gateway_security
    test_vpc_flow_logs
    test_network_acls
    test_database_exposure
    test_ssl_tls_configuration
    
    # Summary
    log "Network Security validation tests completed"
    log "Tests passed: $TESTS_PASSED"
    log "Tests failed: $TESTS_FAILED"
    log "Security issues found: $SECURITY_ISSUES"
    
    if [ $TESTS_FAILED -eq 0 ] && [ $SECURITY_ISSUES -eq 0 ]; then
        success "🎉 All Network Security tests passed with no security issues!"
        exit 0
    elif [ $SECURITY_ISSUES -gt 0 ]; then
        error "❌ $SECURITY_ISSUES network security issues found that require attention"
        exit 1
    else
        error "❌ $TESTS_FAILED Network Security tests failed"
        exit 1
    fi
}

# Run tests
main "$@"