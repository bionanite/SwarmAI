#!/bin/bash

# ============================================================================
# Stage 1 Security Tests - IAM Security Validation
# Tests IAM policies, roles, and security configurations
# ============================================================================

set -e

# Test configuration
TEST_NAME="IAM Security Validation"
ENVIRONMENT="${ENVIRONMENT:-dev}"
AWS_REGION="${AWS_REGION:-us-west-2}"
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

# Test current user permissions
test_current_user_permissions() {
    log "Testing current user permissions..."
    
    # Get current user identity
    local identity=$(aws sts get-caller-identity 2>/dev/null || echo "")
    if [ -z "$identity" ]; then
        error "Cannot get caller identity"
        return 1
    fi
    
    local user_arn=$(echo "$identity" | jq -r '.Arn')
    local account_id=$(echo "$identity" | jq -r '.Account')
    
    log "Current user ARN: $user_arn"
    log "Account ID: $account_id"
    
    # Test basic AWS permissions
    local permissions_tests=(
        "ec2:DescribeVpcs"
        "ec2:DescribeSubnets"
        "ec2:DescribeSecurityGroups"
        "iam:GetUser"
        "sts:GetCallerIdentity"
    )
    
    local failed_permissions=0
    for permission in "${permissions_tests[@]}"; do
        local service=$(echo "$permission" | cut -d: -f1)
        local action=$(echo "$permission" | cut -d: -f2)
        
        case $service in
            "ec2")
                case $action in
                    "DescribeVpcs")
                        if aws ec2 describe-vpcs --max-items 1 >/dev/null 2>&1; then
                            log "Permission verified: $permission"
                        else
                            warning "Permission missing or insufficient: $permission"
                            failed_permissions=$((failed_permissions + 1))
                        fi
                        ;;
                    "DescribeSubnets")
                        if aws ec2 describe-subnets --max-items 1 >/dev/null 2>&1; then
                            log "Permission verified: $permission"
                        else
                            warning "Permission missing or insufficient: $permission"
                            failed_permissions=$((failed_permissions + 1))
                        fi
                        ;;
                    "DescribeSecurityGroups")
                        if aws ec2 describe-security-groups --max-items 1 >/dev/null 2>&1; then
                            log "Permission verified: $permission"
                        else
                            warning "Permission missing or insufficient: $permission"
                            failed_permissions=$((failed_permissions + 1))
                        fi
                        ;;
                esac
                ;;
            "iam")
                if aws iam get-user >/dev/null 2>&1; then
                    log "Permission verified: $permission"
                else
                    log "IAM permission test skipped (may be using role)"
                fi
                ;;
            "sts")
                log "Permission verified: $permission (already tested)"
                ;;
        esac
    done
    
    if [ $failed_permissions -eq 0 ]; then
        success "Current user has required permissions"
    else
        warning "$failed_permissions permission checks failed"
    fi
}

# Test IAM password policy
test_iam_password_policy() {
    log "Testing IAM password policy..."
    
    local password_policy=$(aws iam get-account-password-policy 2>/dev/null || echo "")
    if [ -z "$password_policy" ]; then
        security_issue "No account password policy configured"
        return 1
    fi
    
    # Check password policy requirements
    local min_length=$(echo "$password_policy" | jq -r '.PasswordPolicy.MinimumPasswordLength // 0')
    local require_uppercase=$(echo "$password_policy" | jq -r '.PasswordPolicy.RequireUppercaseCharacters // false')
    local require_lowercase=$(echo "$password_policy" | jq -r '.PasswordPolicy.RequireLowercaseCharacters // false')
    local require_numbers=$(echo "$password_policy" | jq -r '.PasswordPolicy.RequireNumbers // false')
    local require_symbols=$(echo "$password_policy" | jq -r '.PasswordPolicy.RequireSymbols // false')
    local max_age=$(echo "$password_policy" | jq -r '.PasswordPolicy.MaxPasswordAge // 0')
    
    local policy_issues=0
    
    if [ "$min_length" -lt 12 ]; then
        security_issue "Password minimum length is too short: $min_length (recommended: 12+)"
        policy_issues=$((policy_issues + 1))
    else
        log "Password minimum length is adequate: $min_length"
    fi
    
    if [ "$require_uppercase" != "true" ]; then
        security_issue "Password policy does not require uppercase characters"
        policy_issues=$((policy_issues + 1))
    else
        log "Password policy requires uppercase characters"
    fi
    
    if [ "$require_lowercase" != "true" ]; then
        security_issue "Password policy does not require lowercase characters"
        policy_issues=$((policy_issues + 1))
    else
        log "Password policy requires lowercase characters"
    fi
    
    if [ "$require_numbers" != "true" ]; then
        security_issue "Password policy does not require numbers"
        policy_issues=$((policy_issues + 1))
    else
        log "Password policy requires numbers"
    fi
    
    if [ "$require_symbols" != "true" ]; then
        security_issue "Password policy does not require symbols"
        policy_issues=$((policy_issues + 1))
    else
        log "Password policy requires symbols"
    fi
    
    if [ "$max_age" -eq 0 ] || [ "$max_age" -gt 90 ]; then
        warning "Password max age not set or too long: $max_age days (recommended: 90 days)"
    else
        log "Password max age is appropriate: $max_age days"
    fi
    
    if [ $policy_issues -eq 0 ]; then
        success "IAM password policy meets security requirements"
    else
        error "IAM password policy has $policy_issues security issues"
    fi
}

# Test IAM user access keys
test_iam_access_keys() {
    log "Testing IAM user access key security..."
    
    # Get all IAM users
    local users=$(aws iam list-users --query 'Users[].UserName' --output text 2>/dev/null || echo "")
    if [ -z "$users" ]; then
        log "No IAM users found or insufficient permissions"
        return 0
    fi
    
    local total_users=0
    local users_with_old_keys=0
    local users_with_multiple_keys=0
    
    for username in $users; do
        total_users=$((total_users + 1))
        
        # Get access keys for user
        local access_keys=$(aws iam list-access-keys --user-name "$username" 2>/dev/null || echo "")
        if [ -z "$access_keys" ]; then
            continue
        fi
        
        local key_count=$(echo "$access_keys" | jq '.AccessKeyMetadata | length')
        if [ "$key_count" -gt 1 ]; then
            warning "User $username has multiple access keys: $key_count"
            users_with_multiple_keys=$((users_with_multiple_keys + 1))
        fi
        
        # Check key age
        local now=$(date +%s)
        for i in $(seq 0 $((key_count - 1))); do
            local create_date=$(echo "$access_keys" | jq -r ".AccessKeyMetadata[$i].CreateDate")
            local key_id=$(echo "$access_keys" | jq -r ".AccessKeyMetadata[$i].AccessKeyId")
            
            if [ -n "$create_date" ] && [ "$create_date" != "null" ]; then
                local create_timestamp=$(date -d "$create_date" +%s 2>/dev/null || echo "$now")
                local age_days=$(( (now - create_timestamp) / 86400 ))
                
                if [ $age_days -gt 90 ]; then
                    security_issue "User $username has old access key (${age_days} days): $key_id"
                    users_with_old_keys=$((users_with_old_keys + 1))
                fi
            fi
        done
    done
    
    log "Scanned $total_users IAM users"
    if [ $users_with_old_keys -gt 0 ]; then
        warning "$users_with_old_keys users have access keys older than 90 days"
    fi
    if [ $users_with_multiple_keys -gt 0 ]; then
        warning "$users_with_multiple_keys users have multiple access keys"
    fi
    
    if [ $users_with_old_keys -eq 0 ] && [ $users_with_multiple_keys -eq 0 ]; then
        success "IAM access key security checks passed"
    else
        warning "IAM access key security issues found"
    fi
}

# Test MFA enforcement
test_mfa_enforcement() {
    log "Testing MFA enforcement..."
    
    # Get current user
    local current_user=$(aws sts get-caller-identity --query 'Arn' --output text 2>/dev/null | grep -o 'user/[^/]*' | cut -d/ -f2 || echo "")
    
    if [ -n "$current_user" ]; then
        # Check if current user has MFA enabled
        local mfa_devices=$(aws iam list-mfa-devices --user-name "$current_user" 2>/dev/null || echo "")
        if [ -n "$mfa_devices" ]; then
            local mfa_count=$(echo "$mfa_devices" | jq '.MFADevices | length')
            if [ "$mfa_count" -gt 0 ]; then
                success "Current user has MFA enabled ($mfa_count devices)"
            else
                security_issue "Current user does not have MFA enabled"
            fi
        else
            log "Cannot check MFA for current user (may be using role)"
        fi
    else
        log "Current identity is not an IAM user (may be role-based)"
    fi
    
    # Check for MFA enforcement policies
    local policies=$(aws iam list-policies --scope Local --query 'Policies[?contains(PolicyName, `MFA`) || contains(PolicyName, `mfa`)].PolicyName' --output text 2>/dev/null || echo "")
    if [ -n "$policies" ]; then
        success "MFA-related policies found: $policies"
    else
        warning "No MFA enforcement policies found"
    fi
}

# Test IAM roles
test_iam_roles() {
    log "Testing IAM roles configuration..."
    
    # Get IAM roles
    local roles=$(aws iam list-roles --query 'Roles[].RoleName' --output text 2>/dev/null || echo "")
    if [ -z "$roles" ]; then
        log "No IAM roles found or insufficient permissions"
        return 0
    fi
    
    local total_roles=0
    local roles_with_trust_issues=0
    
    for role_name in $roles; do
        total_roles=$((total_roles + 1))
        
        # Get role trust policy
        local trust_policy=$(aws iam get-role --role-name "$role_name" --query 'Role.AssumeRolePolicyDocument' 2>/dev/null || echo "")
        if [ -z "$trust_policy" ]; then
            continue
        fi
        
        # Check for overly permissive trust policies
        local has_wildcard=$(echo "$trust_policy" | jq -r '.Statement[].Principal.AWS // empty' | grep -c '\*' || true)
        if [ "$has_wildcard" -gt 0 ]; then
            security_issue "Role $role_name has wildcard in trust policy"
            roles_with_trust_issues=$((roles_with_trust_issues + 1))
        fi
        
        # Check for cross-account trust without external ID
        local cross_account=$(echo "$trust_policy" | jq -r '.Statement[].Principal.AWS // empty' | grep -v "$(aws sts get-caller-identity --query Account --output text)" | head -1 || echo "")
        if [ -n "$cross_account" ]; then
            local has_external_id=$(echo "$trust_policy" | jq -r '.Statement[].Condition.StringEquals."sts:ExternalId" // empty')
            if [ -z "$has_external_id" ]; then
                warning "Role $role_name allows cross-account access without External ID"
            fi
        fi
    done
    
    log "Scanned $total_roles IAM roles"
    if [ $roles_with_trust_issues -eq 0 ]; then
        success "IAM role trust policies are secure"
    else
        error "$roles_with_trust_issues roles have trust policy security issues"
    fi
}

# Test for unused IAM entities
test_unused_iam_entities() {
    log "Testing for unused IAM entities..."
    
    # This is a simplified check - in production, you'd want more sophisticated unused resource detection
    local current_time=$(date +%s)
    local cutoff_days=90
    local cutoff_time=$((current_time - cutoff_days * 86400))
    
    # Check users
    local users=$(aws iam list-users 2>/dev/null || echo "")
    if [ -n "$users" ]; then
        local unused_users=0
        while IFS= read -r user; do
            local username=$(echo "$user" | jq -r '.UserName')
            local password_last_used=$(echo "$user" | jq -r '.PasswordLastUsed // empty')
            
            if [ -n "$password_last_used" ]; then
                local last_used_time=$(date -d "$password_last_used" +%s 2>/dev/null || echo "$current_time")
                if [ $last_used_time -lt $cutoff_time ]; then
                    warning "User $username has not used password in $cutoff_days+ days"
                    unused_users=$((unused_users + 1))
                fi
            fi
        done < <(echo "$users" | jq -c '.Users[]')
        
        if [ $unused_users -eq 0 ]; then
            success "No unused users detected"
        else
            warning "$unused_users potentially unused users found"
        fi
    fi
}

# Test CloudTrail configuration
test_cloudtrail_security() {
    log "Testing CloudTrail security configuration..."
    
    # Get CloudTrail trails
    local trails=$(aws cloudtrail describe-trails --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$trails" ] || [ "$(echo "$trails" | jq '.trailList | length')" -eq 0 ]; then
        security_issue "No CloudTrail trails configured for audit logging"
        return 1
    fi
    
    local trail_count=$(echo "$trails" | jq '.trailList | length')
    local secure_trails=0
    
    for i in $(seq 0 $((trail_count - 1))); do
        local trail_name=$(echo "$trails" | jq -r ".trailList[$i].Name")
        local is_logging=$(aws cloudtrail get-trail-status --name "$trail_name" --query 'IsLogging' --output text 2>/dev/null || echo "false")
        local is_multi_region=$(echo "$trails" | jq -r ".trailList[$i].IsMultiRegionTrail")
        local log_file_validation=$(echo "$trails" | jq -r ".trailList[$i].LogFileValidationEnabled")
        
        local trail_issues=0
        
        if [ "$is_logging" != "True" ]; then
            security_issue "CloudTrail $trail_name is not actively logging"
            trail_issues=$((trail_issues + 1))
        fi
        
        if [ "$is_multi_region" != "true" ]; then
            warning "CloudTrail $trail_name is not multi-region"
        fi
        
        if [ "$log_file_validation" != "true" ]; then
            security_issue "CloudTrail $trail_name does not have log file validation enabled"
            trail_issues=$((trail_issues + 1))
        fi
        
        if [ $trail_issues -eq 0 ]; then
            secure_trails=$((secure_trails + 1))
            log "CloudTrail $trail_name is properly configured"
        fi
    done
    
    if [ $secure_trails -eq $trail_count ]; then
        success "All CloudTrail trails are securely configured"
    else
        error "Some CloudTrail trails have security issues"
    fi
}

# Test S3 bucket security (for CloudTrail logs)
test_s3_bucket_security() {
    log "Testing S3 bucket security for CloudTrail..."
    
    # Get CloudTrail S3 buckets
    local trails=$(aws cloudtrail describe-trails --region "$AWS_REGION" 2>/dev/null || echo "")
    if [ -z "$trails" ]; then
        warning "Cannot test S3 bucket security (no CloudTrail trails)"
        return 0
    fi
    
    local buckets=($(echo "$trails" | jq -r '.trailList[].S3BucketName' | sort -u))
    
    for bucket in "${buckets[@]}"; do
        if [ "$bucket" = "null" ]; then
            continue
        fi
        
        log "Testing CloudTrail bucket: $bucket"
        
        # Check bucket versioning
        local versioning=$(aws s3api get-bucket-versioning --bucket "$bucket" 2>/dev/null || echo "")
        if [ -n "$versioning" ]; then
            local status=$(echo "$versioning" | jq -r '.Status // "Disabled"')
            if [ "$status" = "Enabled" ]; then
                log "Bucket $bucket has versioning enabled"
            else
                warning "Bucket $bucket does not have versioning enabled"
            fi
        fi
        
        # Check bucket encryption
        local encryption=$(aws s3api get-bucket-encryption --bucket "$bucket" 2>/dev/null || echo "")
        if [ -n "$encryption" ]; then
            log "Bucket $bucket has encryption configured"
        else
            security_issue "Bucket $bucket does not have encryption configured"
        fi
        
        # Check public access block
        local public_access=$(aws s3api get-public-access-block --bucket "$bucket" 2>/dev/null || echo "")
        if [ -n "$public_access" ]; then
            local block_public_acls=$(echo "$public_access" | jq -r '.PublicAccessBlockConfiguration.BlockPublicAcls')
            local block_public_policy=$(echo "$public_access" | jq -r '.PublicAccessBlockConfiguration.BlockPublicPolicy')
            
            if [ "$block_public_acls" = "true" ] && [ "$block_public_policy" = "true" ]; then
                log "Bucket $bucket has proper public access blocks"
            else
                security_issue "Bucket $bucket does not block public access properly"
            fi
        else
            security_issue "Bucket $bucket does not have public access block configured"
        fi
    done
    
    success "S3 bucket security checks completed"
}

# Main test execution
main() {
    log "Starting IAM Security validation tests..."
    log "Environment: $ENVIRONMENT"
    log "AWS Region: $AWS_REGION"
    
    # Check prerequisites
    if ! command -v jq &> /dev/null; then
        error "jq is required but not installed"
        exit 2
    fi
    
    # Run all tests
    test_current_user_permissions
    test_iam_password_policy
    test_iam_access_keys
    test_mfa_enforcement
    test_iam_roles
    test_unused_iam_entities
    test_cloudtrail_security
    test_s3_bucket_security
    
    # Summary
    log "IAM Security validation tests completed"
    log "Tests passed: $TESTS_PASSED"
    log "Tests failed: $TESTS_FAILED"
    log "Security issues found: $SECURITY_ISSUES"
    
    if [ $TESTS_FAILED -eq 0 ] && [ $SECURITY_ISSUES -eq 0 ]; then
        success "🎉 All IAM Security tests passed with no security issues!"
        exit 0
    elif [ $SECURITY_ISSUES -gt 0 ]; then
        error "❌ $SECURITY_ISSUES security issues found that require attention"
        exit 1
    else
        error "❌ $TESTS_FAILED IAM Security tests failed"
        exit 1
    fi
}

# Run tests
main "$@"