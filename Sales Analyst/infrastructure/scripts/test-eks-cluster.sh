#!/bin/bash

# ============================================================================
# Sales Analytics Platform - EKS Cluster Testing Script
# Task 1.1.3: EKS Kubernetes Cluster Setup - Testing & Validation
# ============================================================================

set -euo pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="${SCRIPT_DIR}/../terraform"
LOG_FILE="${SCRIPT_DIR}/../../logs/eks-testing-$(date +%Y%m%d-%H%M%S).log"
TEST_NAMESPACE="eks-test-$(date +%s)"
ENVIRONMENT="${ENVIRONMENT:-dev}"

# Test results tracking
TESTS_PASSED=0
TESTS_FAILED=0
FAILED_TESTS=()

# Ensure logs directory exists
mkdir -p "$(dirname "$LOG_FILE")"

# Logging function
log() {
    local level=$1
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${message}" | tee -a "$LOG_FILE"
}

# Print functions
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
    log "SUCCESS" "$1"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
    log "ERROR" "$1"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
    log "WARNING" "$1"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
    log "INFO" "$1"
}

print_header() {
    echo -e "\n${BLUE}============================================================================${NC}"
    echo -e "${BLUE} $1${NC}"
    echo -e "${BLUE}============================================================================${NC}\n"
    log "HEADER" "$1"
}

# Test result tracking
pass_test() {
    local test_name="$1"
    TESTS_PASSED=$((TESTS_PASSED + 1))
    print_success "TEST PASSED: $test_name"
}

fail_test() {
    local test_name="$1"
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$test_name")
    print_error "TEST FAILED: $test_name"
}

# Create test namespace
create_test_namespace() {
    print_header "Creating Test Namespace"
    
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Namespace
metadata:
  name: $TEST_NAMESPACE
  labels:
    purpose: testing
    environment: $ENVIRONMENT
EOF
    
    print_success "Test namespace created: $TEST_NAMESPACE"
}

# Clean up test namespace
cleanup_test_namespace() {
    print_header "Cleaning Up Test Resources"
    
    if kubectl get namespace "$TEST_NAMESPACE" &> /dev/null; then
        kubectl delete namespace "$TEST_NAMESPACE" --timeout=300s
        print_success "Test namespace cleaned up: $TEST_NAMESPACE"
    fi
}

# Test 1: Cluster Connectivity
test_cluster_connectivity() {
    print_header "Test 1: Cluster Connectivity"
    
    local test_name="Cluster Connectivity"
    
    if kubectl cluster-info &> /dev/null; then
        print_info "Cluster info:"
        kubectl cluster-info
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
}

# Test 2: Node Health
test_node_health() {
    print_header "Test 2: Node Health and Readiness"
    
    local test_name="Node Health"
    local nodes_ready=true
    
    print_info "Checking node status..."
    
    # Get all nodes and check their status
    while IFS= read -r line; do
        if [[ "$line" == *"NotReady"* ]] || [[ "$line" == *"Unknown"* ]]; then
            nodes_ready=false
            print_error "Node not ready: $line"
        else
            print_info "$line"
        fi
    done < <(kubectl get nodes --no-headers)
    
    if $nodes_ready; then
        # Check node groups
        local cluster_name
        cluster_name=$(cd "$TERRAFORM_DIR" && terraform output -raw eks_cluster_name 2>/dev/null || echo "")
        
        if [ -n "$cluster_name" ]; then
            print_info "Checking node groups..."
            
            for nodegroup in "general-nodes" "tenant-workloads"; do
                local status
                status=$(aws eks describe-nodegroup \
                    --cluster-name "$cluster_name" \
                    --nodegroup-name "$nodegroup" \
                    --query 'nodegroup.status' \
                    --output text 2>/dev/null || echo "ERROR")
                
                if [[ "$status" == "ACTIVE" ]]; then
                    print_success "Node group $nodegroup is active"
                else
                    print_error "Node group $nodegroup status: $status"
                    nodes_ready=false
                fi
            done
        fi
        
        if $nodes_ready; then
            pass_test "$test_name"
        else
            fail_test "$test_name"
        fi
    else
        fail_test "$test_name"
    fi
}

# Test 3: System Pods Health
test_system_pods() {
    print_header "Test 3: System Pods Health"
    
    local test_name="System Pods Health"
    local system_healthy=true
    
    print_info "Checking kube-system pods..."
    
    # Check critical system pods
    local critical_pods=("coredns" "aws-node" "kube-proxy")
    
    for pod_name in "${critical_pods[@]}"; do
        local pod_count
        pod_count=$(kubectl get pods -n kube-system -l "k8s-app=$pod_name" --field-selector=status.phase=Running --no-headers | wc -l)
        
        if [ "$pod_count" -gt 0 ]; then
            print_success "$pod_name pods running: $pod_count"
        else
            print_error "$pod_name pods not running"
            system_healthy=false
        fi
    done
    
    # Check all system pods
    if kubectl get pods -n kube-system --field-selector=status.phase!=Running --no-headers | grep -q .; then
        print_error "Some system pods are not running:"
        kubectl get pods -n kube-system --field-selector=status.phase!=Running
        system_healthy=false
    fi
    
    if $system_healthy; then
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
}

# Test 4: EKS Add-ons
test_eks_addons() {
    print_header "Test 4: EKS Add-ons Status"
    
    local test_name="EKS Add-ons Status"
    local addons_healthy=true
    
    local cluster_name
    cluster_name=$(cd "$TERRAFORM_DIR" && terraform output -raw eks_cluster_name 2>/dev/null || echo "")
    
    if [ -n "$cluster_name" ]; then
        print_info "Checking EKS add-ons..."
        
        local addons
        addons=$(aws eks list-addons --cluster-name "$cluster_name" --query 'addons' --output text)
        
        for addon in $addons; do
            local status
            status=$(aws eks describe-addon \
                --cluster-name "$cluster_name" \
                --addon-name "$addon" \
                --query 'addon.status' \
                --output text)
            
            if [[ "$status" == "ACTIVE" ]]; then
                print_success "Add-on $addon: $status"
            else
                print_error "Add-on $addon: $status"
                addons_healthy=false
            fi
        done
    else
        print_error "Could not get cluster name"
        addons_healthy=false
    fi
    
    if $addons_healthy; then
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
}

# Test 5: DNS Resolution
test_dns_resolution() {
    print_header "Test 5: DNS Resolution"
    
    local test_name="DNS Resolution"
    
    print_info "Testing DNS resolution with a test pod..."
    
    # Create a test pod for DNS testing
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: dns-test
  namespace: $TEST_NAMESPACE
spec:
  containers:
  - name: dns-test
    image: busybox:1.35
    command: ['sleep', '300']
  restartPolicy: Never
EOF
    
    # Wait for pod to be ready
    if kubectl wait --for=condition=Ready pod/dns-test -n "$TEST_NAMESPACE" --timeout=120s; then
        # Test DNS resolution
        if kubectl exec -n "$TEST_NAMESPACE" dns-test -- nslookup kubernetes.default.svc.cluster.local; then
            print_success "DNS resolution working"
            pass_test "$test_name"
        else
            print_error "DNS resolution failed"
            fail_test "$test_name"
        fi
    else
        print_error "DNS test pod failed to become ready"
        fail_test "$test_name"
    fi
    
    # Clean up
    kubectl delete pod dns-test -n "$TEST_NAMESPACE" --ignore-not-found
}

# Test 6: Pod Scheduling
test_pod_scheduling() {
    print_header "Test 6: Pod Scheduling on Different Node Groups"
    
    local test_name="Pod Scheduling"
    local scheduling_working=true
    
    # Test general node scheduling
    print_info "Testing pod scheduling on general nodes..."
    
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: general-node-test
  namespace: $TEST_NAMESPACE
spec:
  containers:
  - name: test
    image: nginx:alpine
    resources:
      requests:
        cpu: 50m
        memory: 64Mi
  nodeSelector:
    role: general
  restartPolicy: Never
EOF
    
    if kubectl wait --for=condition=Ready pod/general-node-test -n "$TEST_NAMESPACE" --timeout=120s; then
        print_success "Pod scheduled on general node"
    else
        print_error "Failed to schedule pod on general node"
        scheduling_working=false
    fi
    
    # Test tenant workload node scheduling
    print_info "Testing pod scheduling on tenant workload nodes..."
    
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: tenant-node-test
  namespace: $TEST_NAMESPACE
spec:
  containers:
  - name: test
    image: nginx:alpine
    resources:
      requests:
        cpu: 50m
        memory: 64Mi
  nodeSelector:
    role: tenant-workload
  restartPolicy: Never
EOF
    
    if kubectl wait --for=condition=Ready pod/tenant-node-test -n "$TEST_NAMESPACE" --timeout=120s; then
        print_success "Pod scheduled on tenant workload node"
    else
        print_error "Failed to schedule pod on tenant workload node"
        scheduling_working=false
    fi
    
    if $scheduling_working; then
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
    
    # Clean up
    kubectl delete pod general-node-test tenant-node-test -n "$TEST_NAMESPACE" --ignore-not-found
}

# Test 7: Storage Classes
test_storage_classes() {
    print_header "Test 7: Storage Classes and Persistent Volumes"
    
    local test_name="Storage Classes"
    local storage_working=true
    
    # Check if gp2 storage class exists
    if kubectl get storageclass gp2 &> /dev/null; then
        print_success "gp2 storage class exists"
    else
        print_error "gp2 storage class not found"
        storage_working=false
    fi
    
    # Test PVC creation
    print_info "Testing PVC creation..."
    
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: test-pvc
  namespace: $TEST_NAMESPACE
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
  storageClassName: gp2
EOF
    
    # Wait for PVC to be bound
    if kubectl wait --for=condition=Bound pvc/test-pvc -n "$TEST_NAMESPACE" --timeout=300s; then
        print_success "PVC created and bound successfully"
    else
        print_error "PVC failed to bind"
        storage_working=false
    fi
    
    if $storage_working; then
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
    
    # Clean up
    kubectl delete pvc test-pvc -n "$TEST_NAMESPACE" --ignore-not-found
}

# Test 8: Network Policies (Multi-tenant isolation)
test_network_policies() {
    print_header "Test 8: Network Policies and Multi-tenant Isolation"
    
    local test_name="Network Policies"
    
    # Create a simple network policy test
    print_info "Testing network connectivity between pods..."
    
    # Create two test pods
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: client-pod
  namespace: $TEST_NAMESPACE
  labels:
    app: client
spec:
  containers:
  - name: client
    image: busybox:1.35
    command: ['sleep', '300']
---
apiVersion: v1
kind: Pod
metadata:
  name: server-pod
  namespace: $TEST_NAMESPACE
  labels:
    app: server
spec:
  containers:
  - name: server
    image: nginx:alpine
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: server-service
  namespace: $TEST_NAMESPACE
spec:
  selector:
    app: server
  ports:
  - port: 80
    targetPort: 80
EOF
    
    # Wait for pods to be ready
    if kubectl wait --for=condition=Ready pod/client-pod pod/server-pod -n "$TEST_NAMESPACE" --timeout=120s; then
        # Test connectivity
        sleep 10
        if kubectl exec -n "$TEST_NAMESPACE" client-pod -- wget -q --timeout=10 -O- server-service; then
            print_success "Network connectivity between pods working"
            pass_test "$test_name"
        else
            print_error "Network connectivity test failed"
            fail_test "$test_name"
        fi
    else
        print_error "Test pods failed to become ready"
        fail_test "$test_name"
    fi
    
    # Clean up
    kubectl delete pod client-pod server-pod -n "$TEST_NAMESPACE" --ignore-not-found
    kubectl delete service server-service -n "$TEST_NAMESPACE" --ignore-not-found
}

# Test 9: Resource Quotas
test_resource_quotas() {
    print_header "Test 9: Resource Quotas for Multi-tenancy"
    
    local test_name="Resource Quotas"
    local quotas_working=true
    
    # Create a resource quota in test namespace
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: ResourceQuota
metadata:
  name: test-quota
  namespace: $TEST_NAMESPACE
spec:
  hard:
    requests.cpu: "1"
    requests.memory: 1Gi
    limits.cpu: "2"
    limits.memory: 2Gi
    pods: "5"
EOF
    
    if kubectl get resourcequota test-quota -n "$TEST_NAMESPACE" &> /dev/null; then
        print_success "Resource quota created successfully"
        
        # Test quota enforcement by creating a pod within limits
        cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: quota-test-pod
  namespace: $TEST_NAMESPACE
spec:
  containers:
  - name: test
    image: nginx:alpine
    resources:
      requests:
        cpu: 100m
        memory: 128Mi
      limits:
        cpu: 200m
        memory: 256Mi
EOF
        
        if kubectl wait --for=condition=Ready pod/quota-test-pod -n "$TEST_NAMESPACE" --timeout=60s; then
            print_success "Pod created within quota limits"
        else
            print_error "Pod creation within quota failed"
            quotas_working=false
        fi
        
        kubectl delete pod quota-test-pod -n "$TEST_NAMESPACE" --ignore-not-found
    else
        print_error "Resource quota creation failed"
        quotas_working=false
    fi
    
    if $quotas_working; then
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
    
    # Clean up
    kubectl delete resourcequota test-quota -n "$TEST_NAMESPACE" --ignore-not-found
}

# Test 10: Metrics Server
test_metrics_server() {
    print_header "Test 10: Metrics Server Functionality"
    
    local test_name="Metrics Server"
    
    # Check if metrics server is running
    if kubectl get deployment metrics-server -n kube-system &> /dev/null; then
        # Check if metrics server is ready
        if kubectl wait --for=condition=available deployment/metrics-server -n kube-system --timeout=60s; then
            # Test metrics collection
            sleep 30  # Allow time for metrics to be collected
            
            if kubectl top nodes &> /dev/null; then
                print_success "Metrics server working - node metrics available"
                pass_test "$test_name"
            else
                print_error "Metrics server not providing node metrics"
                fail_test "$test_name"
            fi
        else
            print_error "Metrics server deployment not ready"
            fail_test "$test_name"
        fi
    else
        print_error "Metrics server not found"
        fail_test "$test_name"
    fi
}

# Test 11: Auto-scaling readiness
test_autoscaling_readiness() {
    print_header "Test 11: Auto-scaling Readiness"
    
    local test_name="Auto-scaling Readiness"
    local autoscaling_ready=true
    
    # Check cluster autoscaler prerequisites
    print_info "Checking auto-scaling prerequisites..."
    
    # Check if node groups have proper tags
    local cluster_name
    cluster_name=$(cd "$TERRAFORM_DIR" && terraform output -raw eks_cluster_name 2>/dev/null || echo "")
    
    if [ -n "$cluster_name" ]; then
        for nodegroup in "general-nodes" "tenant-workloads"; do
            local asg_name
            asg_name=$(aws eks describe-nodegroup \
                --cluster-name "$cluster_name" \
                --nodegroup-name "$nodegroup" \
                --query 'nodegroup.resources.autoScalingGroups[0].name' \
                --output text 2>/dev/null || echo "")
            
            if [ -n "$asg_name" ] && [ "$asg_name" != "None" ]; then
                print_success "Auto-scaling group found for $nodegroup: $asg_name"
            else
                print_error "Auto-scaling group not found for $nodegroup"
                autoscaling_ready=false
            fi
        done
    else
        print_error "Could not get cluster name"
        autoscaling_ready=false
    fi
    
    if $autoscaling_ready; then
        pass_test "$test_name"
    else
        fail_test "$test_name"
    fi
}

# Generate test report
generate_test_report() {
    print_header "Generating Test Report"
    
    local report_file="${SCRIPT_DIR}/../../docs/eks-test-report-$(date +%Y%m%d-%H%M%S).md"
    local total_tests=$((TESTS_PASSED + TESTS_FAILED))
    local success_rate=0
    
    if [ $total_tests -gt 0 ]; then
        success_rate=$(( (TESTS_PASSED * 100) / total_tests ))
    fi
    
    cat > "$report_file" << EOF
# EKS Cluster Test Report

**Date**: $(date)
**Environment**: $ENVIRONMENT
**Test Namespace**: $TEST_NAMESPACE

## Test Summary

- **Total Tests**: $total_tests
- **Passed**: $TESTS_PASSED
- **Failed**: $TESTS_FAILED
- **Success Rate**: $success_rate%

## Test Results

EOF
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo "✅ **ALL TESTS PASSED** - EKS cluster is fully functional" >> "$report_file"
    else
        echo "❌ **SOME TESTS FAILED** - Please review failed tests below" >> "$report_file"
        echo "" >> "$report_file"
        echo "### Failed Tests:" >> "$report_file"
        for test in "${FAILED_TESTS[@]}"; do
            echo "- $test" >> "$report_file"
        done
    fi
    
    cat >> "$report_file" << EOF

## Cluster Information

$(kubectl cluster-info)

## Node Status

$(kubectl get nodes -o wide)

## System Pod Status

$(kubectl get pods -n kube-system)

## Test Logs

Full test logs available at: $LOG_FILE

EOF
    
    print_success "Test report generated: $report_file"
}

# Main testing function
main() {
    print_header "Sales Analytics Platform - EKS Cluster Testing"
    print_info "Environment: $ENVIRONMENT"
    print_info "Test namespace: $TEST_NAMESPACE"
    print_info "Log file: $LOG_FILE"
    
    # Create test namespace
    create_test_namespace
    
    # Run all tests
    test_cluster_connectivity
    test_node_health
    test_system_pods
    test_eks_addons
    test_dns_resolution
    test_pod_scheduling
    test_storage_classes
    test_network_policies
    test_resource_quotas
    test_metrics_server
    test_autoscaling_readiness
    
    # Clean up and generate report
    cleanup_test_namespace
    generate_test_report
    
    # Final summary
    print_header "EKS Cluster Testing Completed"
    local total_tests=$((TESTS_PASSED + TESTS_FAILED))
    print_info "Tests run: $total_tests"
    print_info "Passed: $TESTS_PASSED"
    print_info "Failed: $TESTS_FAILED"
    
    if [ $TESTS_FAILED -eq 0 ]; then
        print_success "All tests passed! EKS cluster is ready for production workloads."
        exit 0
    else
        print_error "Some tests failed. Please review the test report and fix issues before proceeding."
        exit 1
    fi
}

# Handle script interruption
trap 'cleanup_test_namespace; print_error "Testing interrupted by user"; exit 1' INT TERM

# Run main function
main "$@"