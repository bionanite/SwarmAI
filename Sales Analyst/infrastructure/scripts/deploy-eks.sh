#!/bin/bash

# ============================================================================
# Sales Analytics Platform - EKS Cluster Deployment Script
# Task 1.1.3: EKS Kubernetes Cluster Setup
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
LOG_FILE="${SCRIPT_DIR}/../../logs/eks-deployment-$(date +%Y%m%d-%H%M%S).log"
ENVIRONMENT="${ENVIRONMENT:-dev}"
AWS_REGION="${AWS_REGION:-us-west-2}"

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

# Check prerequisites
check_prerequisites() {
    print_header "Checking Prerequisites"
    
    local missing_tools=()
    
    # Check required tools
    for tool in terraform aws kubectl jq; do
        if ! command -v "$tool" &> /dev/null; then
            missing_tools+=("$tool")
        else
            print_success "$tool is installed"
        fi
    done
    
    if [ ${#missing_tools[@]} -ne 0 ]; then
        print_error "Missing required tools: ${missing_tools[*]}"
        print_info "Please install the missing tools and try again"
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured or invalid"
        print_info "Please configure AWS credentials using 'aws configure' or environment variables"
        exit 1
    fi
    
    print_success "AWS credentials are valid"
    
    # Check Terraform directory
    if [ ! -d "$TERRAFORM_DIR" ]; then
        print_error "Terraform directory not found: $TERRAFORM_DIR"
        exit 1
    fi
    
    print_success "All prerequisites satisfied"
}

# Initialize Terraform
terraform_init() {
    print_header "Initializing Terraform"
    
    cd "$TERRAFORM_DIR"
    
    # Initialize Terraform
    if terraform init; then
        print_success "Terraform initialized successfully"
    else
        print_error "Terraform initialization failed"
        exit 1
    fi
    
    # Validate Terraform configuration
    if terraform validate; then
        print_success "Terraform configuration is valid"
    else
        print_error "Terraform configuration validation failed"
        exit 1
    fi
}

# Plan Terraform deployment
terraform_plan() {
    print_header "Planning Terraform Deployment"
    
    cd "$TERRAFORM_DIR"
    
    # Create plan file
    local plan_file="eks-deployment-${ENVIRONMENT}.tfplan"
    
    if terraform plan \
        -var-file="environments/${ENVIRONMENT}/terraform.tfvars" \
        -out="$plan_file"; then
        print_success "Terraform plan created successfully"
        print_info "Plan file: $plan_file"
    else
        print_error "Terraform planning failed"
        exit 1
    fi
    
    # Show plan summary
    print_info "Terraform plan summary:"
    terraform show -no-color "$plan_file" | head -50
    
    # Confirm deployment
    echo -e "\n${YELLOW}Do you want to proceed with the EKS cluster deployment? (yes/no): ${NC}"
    read -r confirmation
    
    if [[ "$confirmation" != "yes" ]]; then
        print_warning "Deployment cancelled by user"
        exit 0
    fi
}

# Deploy EKS cluster
deploy_eks() {
    print_header "Deploying EKS Cluster"
    
    cd "$TERRAFORM_DIR"
    
    local plan_file="eks-deployment-${ENVIRONMENT}.tfplan"
    
    if terraform apply "$plan_file"; then
        print_success "EKS cluster deployed successfully"
    else
        print_error "EKS cluster deployment failed"
        exit 1
    fi
    
    # Clean up plan file
    rm -f "$plan_file"
}

# Configure kubectl
configure_kubectl() {
    print_header "Configuring kubectl"
    
    cd "$TERRAFORM_DIR"
    
    # Get cluster name from Terraform output
    local cluster_name
    cluster_name=$(terraform output -raw eks_cluster_name 2>/dev/null || echo "")
    
    if [ -z "$cluster_name" ]; then
        print_error "Failed to get cluster name from Terraform output"
        exit 1
    fi
    
    print_info "Cluster name: $cluster_name"
    
    # Update kubeconfig
    if aws eks update-kubeconfig \
        --region "$AWS_REGION" \
        --name "$cluster_name" \
        --alias "$cluster_name"; then
        print_success "kubectl configured successfully"
    else
        print_error "Failed to configure kubectl"
        exit 1
    fi
    
    # Test cluster connectivity
    print_info "Testing cluster connectivity..."
    if kubectl cluster-info; then
        print_success "Cluster connectivity test passed"
    else
        print_error "Cluster connectivity test failed"
        exit 1
    fi
}

# Verify EKS cluster
verify_cluster() {
    print_header "Verifying EKS Cluster"
    
    # Check cluster status
    print_info "Checking cluster status..."
    if kubectl get nodes; then
        print_success "Cluster nodes are ready"
    else
        print_error "Failed to get cluster nodes"
        exit 1
    fi
    
    # Check system pods
    print_info "Checking system pods..."
    kubectl get pods -n kube-system
    
    # Check node groups
    print_info "Checking node groups..."
    local cluster_name
    cluster_name=$(terraform output -raw eks_cluster_name 2>/dev/null || echo "")
    
    aws eks describe-nodegroup \
        --cluster-name "$cluster_name" \
        --nodegroup-name "general-nodes" \
        --query 'nodegroup.status' \
        --output text
    
    aws eks describe-nodegroup \
        --cluster-name "$cluster_name" \
        --nodegroup-name "tenant-workloads" \
        --query 'nodegroup.status' \
        --output text
    
    print_success "EKS cluster verification completed"
}

# Deploy cluster monitoring
deploy_monitoring() {
    print_header "Deploying Cluster Monitoring"
    
    # Create monitoring namespace
    kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
    
    # Deploy metrics server if not already present
    if ! kubectl get deployment metrics-server -n kube-system &> /dev/null; then
        print_info "Deploying metrics server..."
        kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
    fi
    
    # Wait for metrics server to be ready
    print_info "Waiting for metrics server to be ready..."
    kubectl wait --for=condition=available --timeout=300s deployment/metrics-server -n kube-system
    
    print_success "Cluster monitoring deployed successfully"
}

# Create multi-tenant namespaces
create_tenant_namespaces() {
    print_header "Creating Multi-Tenant Namespaces"
    
    # Create tenant namespaces
    local tenant_namespaces=("tenant-starter" "tenant-professional" "tenant-enterprise")
    
    for namespace in "${tenant_namespaces[@]}"; do
        print_info "Creating namespace: $namespace"
        
        cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Namespace
metadata:
  name: $namespace
  labels:
    tier: multi-tenant
    plan: ${namespace#tenant-}
    environment: $ENVIRONMENT
  annotations:
    description: "Multi-tenant namespace for ${namespace#tenant-} plan"
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: ${namespace}-quota
  namespace: $namespace
spec:
  hard:
    requests.cpu: "2"
    requests.memory: 4Gi
    limits.cpu: "4"
    limits.memory: 8Gi
    persistentvolumeclaims: "10"
    pods: "20"
    services: "10"
EOF
    done
    
    print_success "Multi-tenant namespaces created successfully"
}

# Test cluster scaling
test_cluster_scaling() {
    print_header "Testing Cluster Auto-Scaling"
    
    print_info "Deploying test workload to trigger scaling..."
    
    # Deploy a test workload that will trigger node scaling
    cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: scaling-test
  namespace: default
spec:
  replicas: 10
  selector:
    matchLabels:
      app: scaling-test
  template:
    metadata:
      labels:
        app: scaling-test
    spec:
      containers:
      - name: test-container
        image: nginx:alpine
        resources:
          requests:
            cpu: 100m
            memory: 128Mi
          limits:
            cpu: 200m
            memory: 256Mi
      nodeSelector:
        workload: tenant
EOF
    
    print_info "Waiting for pods to be scheduled..."
    sleep 60
    
    # Check pod status
    kubectl get pods -l app=scaling-test
    
    # Check node count
    local node_count
    node_count=$(kubectl get nodes --no-headers | wc -l)
    print_info "Current node count: $node_count"
    
    # Clean up test deployment
    print_info "Cleaning up test deployment..."
    kubectl delete deployment scaling-test
    
    print_success "Cluster scaling test completed"
}

# Generate deployment report
generate_report() {
    print_header "Generating Deployment Report"
    
    local report_file="${SCRIPT_DIR}/../../docs/eks-deployment-report-$(date +%Y%m%d-%H%M%S).md"
    
    cat > "$report_file" << EOF
# EKS Cluster Deployment Report

**Date**: $(date)
**Environment**: $ENVIRONMENT
**AWS Region**: $AWS_REGION

## Cluster Information

$(cd "$TERRAFORM_DIR" && terraform output eks_multi_tenant_config)

## Node Groups

### General Nodes
$(kubectl get nodes -l workload!=tenant -o wide)

### Tenant Workload Nodes
$(kubectl get nodes -l workload=tenant -o wide)

## System Pods Status

$(kubectl get pods -n kube-system)

## Multi-Tenant Namespaces

$(kubectl get namespaces -l tier=multi-tenant)

## Resource Quotas

$(kubectl get resourcequota --all-namespaces)

## Deployment Logs

See full deployment logs at: $LOG_FILE

EOF
    
    print_success "Deployment report generated: $report_file"
}

# Main deployment function
main() {
    print_header "Sales Analytics Platform - EKS Cluster Deployment"
    print_info "Environment: $ENVIRONMENT"
    print_info "AWS Region: $AWS_REGION"
    print_info "Log file: $LOG_FILE"
    
    # Run deployment steps
    check_prerequisites
    terraform_init
    terraform_plan
    deploy_eks
    configure_kubectl
    verify_cluster
    deploy_monitoring
    create_tenant_namespaces
    test_cluster_scaling
    generate_report
    
    print_header "EKS Cluster Deployment Completed Successfully"
    print_success "Your multi-tenant EKS cluster is ready for use!"
    print_info "Next steps:"
    print_info "1. Review the deployment report"
    print_info "2. Set up Prometheus and Grafana monitoring"
    print_info "3. Configure tenant-specific RBAC policies"
    print_info "4. Deploy application workloads"
}

# Handle script interruption
trap 'print_error "Script interrupted by user"; exit 1' INT TERM

# Run main function
main "$@"