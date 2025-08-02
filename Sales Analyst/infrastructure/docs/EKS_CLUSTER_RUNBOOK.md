# 🚀 EKS Cluster Operations Runbook

## Sales Analytics Platform - Multi-Tenant Kubernetes Infrastructure

**Version**: 1.0  
**Date**: December 2024  
**Task**: 1.1.3 - EKS Kubernetes Cluster Setup  

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Deployment](#deployment)
4. [Operations](#operations)
5. [Monitoring](#monitoring)
6. [Troubleshooting](#troubleshooting)
7. [Security](#security)
8. [Maintenance](#maintenance)
9. [Emergency Procedures](#emergency-procedures)

---

## 🏗️ Overview

### Cluster Specifications

| Component | Specification |
|-----------|---------------|
| **Cluster Version** | Kubernetes 1.28 |
| **Node Groups** | 2 (General + Tenant Workloads) |
| **Instance Types** | t3.medium, t3.large, t3.xlarge |
| **Encryption** | KMS encrypted (secrets, EBS volumes) |
| **Networking** | VPC CNI, private subnets |
| **Add-ons** | VPC CNI, CoreDNS, Kube-proxy, EBS CSI |

### Multi-Tenant Configuration

- **General Nodes**: System workloads, monitoring, ingress
- **Tenant Workload Nodes**: Application workloads with tenant isolation
- **Resource Quotas**: Per-tenant namespace limits
- **Network Isolation**: Security groups + network policies
- **RBAC**: Tenant-specific role bindings

---

## 🏛️ Architecture

### Node Groups

#### General Nodes (`general-nodes`)
```yaml
Purpose: System workloads and shared services
Instance Types: [t3.medium, t3.large]
Min Size: 1
Max Size: 10
Desired: 3
Labels:
  role: general
  environment: ${environment}
  workload: system
Taints: None
```

#### Tenant Workload Nodes (`tenant-workloads`)
```yaml
Purpose: Multi-tenant application workloads
Instance Types: [t3.large, t3.xlarge]
Min Size: 2
Max Size: 20
Desired: 3+
Labels:
  role: tenant-workload
  environment: ${environment}
  workload: application
  tier: multi-tenant
Taints: None (isolated via resource quotas and RBAC)
```

### Security Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    EKS Cluster Security                     │
├─────────────────────────────────────────────────────────────┤
│ Control Plane                                               │
│ ├── Private API endpoint access                            │
│ ├── Audit logging enabled (all log types)                 │
│ ├── Secrets encryption with KMS                           │
│ └── OIDC provider for service accounts                    │
├─────────────────────────────────────────────────────────────┤
│ Worker Nodes                                               │
│ ├── Private subnet deployment                             │
│ ├── IMDSv2 enforced                                       │
│ ├── EBS encryption with KMS                               │
│ └── Security groups (cluster + nodes)                     │
├─────────────────────────────────────────────────────────────┤
│ Multi-Tenant Isolation                                    │
│ ├── Namespace-based isolation                             │
│ ├── Resource quotas per tenant                            │
│ ├── RBAC with tenant context                              │
│ └── Network policies (future implementation)              │
└─────────────────────────────────────────────────────────────┘
```

---

## 🚀 Deployment

### Prerequisites

1. **Tools Required**:
   ```bash
   # Install required tools
   brew install terraform awscli kubectl jq
   
   # Verify versions
   terraform --version  # >= 1.0
   aws --version        # >= 2.0
   kubectl version --client  # >= 1.28
   ```

2. **AWS Credentials**:
   ```bash
   # Configure AWS credentials
   aws configure
   
   # Verify access
   aws sts get-caller-identity
   ```

3. **Terraform Backend**:
   ```bash
   # Ensure S3 backend is configured
   aws s3 ls s3://your-terraform-state-bucket
   ```

### Deployment Steps

#### Step 1: Deploy EKS Cluster

```bash
# Navigate to scripts directory
cd infrastructure/scripts

# Set environment variables
export ENVIRONMENT=dev  # or staging, prod
export AWS_REGION=us-west-2

# Deploy the cluster
./deploy-eks.sh
```

#### Step 2: Verify Deployment

```bash
# Run comprehensive tests
./test-eks-cluster.sh

# Quick health check
kubectl get nodes
kubectl get pods -n kube-system
```

#### Step 3: Configure kubectl

```bash
# Update kubeconfig
aws eks update-kubeconfig \
  --region us-west-2 \
  --name sales-analytics-dev \
  --alias sales-analytics-dev

# Verify context
kubectl config current-context
```

---

## ⚙️ Operations

### Daily Operations

#### Node Management

```bash
# Check node status
kubectl get nodes -o wide

# Check node resource usage
kubectl top nodes

# Describe node details
kubectl describe node <node-name>

# Check node group status
aws eks describe-nodegroup \
  --cluster-name sales-analytics-dev \
  --nodegroup-name general-nodes
```

#### Pod Management

```bash
# List all pods across namespaces
kubectl get pods --all-namespaces

# Check specific namespace
kubectl get pods -n tenant-starter

# Check resource usage
kubectl top pods --all-namespaces

# Get pod logs
kubectl logs <pod-name> -n <namespace>
```

#### Storage Management

```bash
# Check persistent volumes
kubectl get pv

# Check persistent volume claims
kubectl get pvc --all-namespaces

# Check storage classes
kubectl get storageclass
```

### Multi-Tenant Operations

#### Tenant Namespace Management

```bash
# Create new tenant namespace
kubectl create namespace tenant-new-customer

# Apply resource quota
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: ResourceQuota
metadata:
  name: tenant-new-customer-quota
  namespace: tenant-new-customer
spec:
  hard:
    requests.cpu: "4"
    requests.memory: 8Gi
    limits.cpu: "8"
    limits.memory: 16Gi
    persistentvolumeclaims: "20"
    pods: "50"
    services: "20"
EOF

# Check resource usage per tenant
kubectl describe resourcequota -n tenant-new-customer
```

#### Tenant Workload Deployment

```bash
# Deploy tenant application
kubectl apply -f tenant-application.yaml -n tenant-customer

# Check deployment status
kubectl get deployments -n tenant-customer

# Scale tenant application
kubectl scale deployment app-deployment \
  --replicas=5 \
  -n tenant-customer
```

### Scaling Operations

#### Manual Scaling

```bash
# Scale node group
aws eks update-nodegroup-config \
  --cluster-name sales-analytics-dev \
  --nodegroup-name tenant-workloads \
  --scaling-config minSize=3,maxSize=15,desiredSize=5

# Scale deployment
kubectl scale deployment myapp --replicas=10
```

#### Auto-scaling Configuration

```bash
# Install cluster autoscaler (if not already installed)
kubectl apply -f https://raw.githubusercontent.com/kubernetes/autoscaler/master/cluster-autoscaler/cloudprovider/aws/examples/cluster-autoscaler-autodiscover.yaml

# Configure cluster autoscaler
kubectl -n kube-system annotate deployment.apps/cluster-autoscaler \
  cluster-autoscaler.kubernetes.io/safe-to-evict="false"

kubectl -n kube-system edit deployment.apps/cluster-autoscaler
# Add: --node-group-auto-discovery=asg:tag=k8s.io/cluster-autoscaler/enabled,k8s.io/cluster-autoscaler/sales-analytics-dev
```

---

## 📊 Monitoring

### Cluster Health Monitoring

#### Essential Health Checks

```bash
# Cluster info
kubectl cluster-info

# Component status
kubectl get componentstatuses

# Node readiness
kubectl get nodes

# Critical pod status
kubectl get pods -n kube-system

# Service status
kubectl get svc --all-namespaces
```

#### Resource Monitoring

```bash
# Cluster resource usage
kubectl top nodes
kubectl top pods --all-namespaces

# Detailed resource analysis
kubectl describe nodes | grep -A 5 "Allocated resources"

# Check for resource pressure
kubectl describe nodes | grep -E "(MemoryPressure|DiskPressure|PIDPressure)"
```

### Multi-Tenant Monitoring

#### Per-Tenant Resource Usage

```bash
# Check tenant namespace resources
for ns in $(kubectl get ns -l tier=multi-tenant -o name | cut -d/ -f2); do
  echo "=== Namespace: $ns ==="
  kubectl top pods -n $ns
  kubectl describe resourcequota -n $ns
  echo ""
done
```

#### Tenant Isolation Verification

```bash
# Verify network isolation
kubectl get networkpolicies --all-namespaces

# Check RBAC policies
kubectl get rolebindings --all-namespaces -l tier=multi-tenant

# Verify resource quotas
kubectl get resourcequotas --all-namespaces -l tier=multi-tenant
```

### Monitoring Setup

#### Prometheus and Grafana (Future Implementation)

```bash
# Add Helm repository
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace \
  --set grafana.enabled=true

# Access Grafana
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80
# Visit http://localhost:3000 (admin/prom-operator)
```

---

## 🔧 Troubleshooting

### Common Issues

#### Node Issues

**Problem**: Nodes in NotReady state
```bash
# Diagnose node issues
kubectl describe node <node-name>
kubectl get events --sort-by=.metadata.creationTimestamp

# Check node logs
aws ssm start-session --target <instance-id>
sudo journalctl -u kubelet -f

# Common fixes
sudo systemctl restart kubelet
sudo systemctl restart docker
```

**Problem**: Node group failed to launch
```bash
# Check auto-scaling group
aws autoscaling describe-auto-scaling-groups \
  --query 'AutoScalingGroups[?contains(Tags[?Key==`eks:cluster-name`].Value, `sales-analytics-dev`)]'

# Check launch template
aws ec2 describe-launch-templates

# Check security groups
aws ec2 describe-security-groups --group-ids <sg-id>
```

#### Pod Issues

**Problem**: Pods stuck in Pending state
```bash
# Check pod events
kubectl describe pod <pod-name> -n <namespace>

# Check resource availability
kubectl top nodes
kubectl describe nodes | grep -A 5 "Allocated resources"

# Check node selectors and taints
kubectl get nodes --show-labels
kubectl describe node <node-name> | grep Taints
```

**Problem**: Pods failing to start
```bash
# Check pod logs
kubectl logs <pod-name> -n <namespace> --previous

# Check image pull issues
kubectl describe pod <pod-name> -n <namespace>

# Check resource limits
kubectl describe pod <pod-name> -n <namespace> | grep -A 10 Limits
```

#### DNS Issues

**Problem**: DNS resolution failing
```bash
# Test DNS from pod
kubectl run -it --rm debug --image=busybox --restart=Never -- sh
nslookup kubernetes.default.svc.cluster.local

# Check CoreDNS pods
kubectl get pods -n kube-system -l k8s-app=kube-dns

# Check CoreDNS configuration
kubectl get configmap coredns -n kube-system -o yaml
```

#### Storage Issues

**Problem**: PVC stuck in Pending
```bash
# Check storage class
kubectl get storageclass

# Check available storage
kubectl get pv

# Check EBS CSI driver
kubectl get pods -n kube-system -l app=ebs-csi-controller

# Check AWS permissions
aws sts get-caller-identity
aws iam get-role --role-name <node-group-role-name>
```

### Performance Issues

#### High Resource Usage

```bash
# Identify resource-heavy pods
kubectl top pods --all-namespaces --sort-by=cpu
kubectl top pods --all-namespaces --sort-by=memory

# Check node resource pressure
kubectl describe nodes | grep -E "(cpu|memory|pods).*pressure"

# Analyze resource requests vs limits
kubectl describe nodes | grep -A 20 "Allocated resources"
```

#### Network Performance

```bash
# Test network connectivity
kubectl run netshoot --rm -i --tty --image nicolaka/netshoot -- /bin/bash

# Check CNI logs
kubectl logs -n kube-system -l k8s-app=aws-node

# Monitor network policies
kubectl get networkpolicies --all-namespaces
```

---

## 🔒 Security

### Security Best Practices

#### RBAC Configuration

```bash
# Create tenant-specific service account
kubectl create serviceaccount tenant-sa -n tenant-customer

# Create role for tenant
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: tenant-customer
  name: tenant-role
rules:
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "secrets"]
  verbs: ["get", "list", "create", "update", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets"]
  verbs: ["get", "list", "create", "update", "patch", "delete"]
EOF

# Bind role to service account
kubectl create rolebinding tenant-binding \
  --role=tenant-role \
  --serviceaccount=tenant-customer:tenant-sa \
  -n tenant-customer
```

#### Security Scanning

```bash
# Scan for security issues
kubectl run kube-bench --rm -it \
  --image aquasec/kube-bench:latest \
  --restart=Never \
  --overrides='{"spec":{"hostPID":true,"nodeSelector":{"node-role.kubernetes.io/master":""},"tolerations":[{"operator":"Exists"}]}}' \
  -- --version 1.20

# Check pod security standards
kubectl get pods --all-namespaces -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.securityContext}{"\n"}{end}'
```

#### Secret Management

```bash
# Create encrypted secret
kubectl create secret generic app-secret \
  --from-literal=database-password=secretpassword \
  -n tenant-customer

# Verify encryption at rest
aws kms describe-key --key-id <kms-key-id>

# Check secret usage
kubectl get secrets --all-namespaces
```

### Audit and Compliance

#### Enable Audit Logging

Audit logging is enabled by default. Check logs:

```bash
# View audit logs in CloudWatch
aws logs describe-log-groups --log-group-name-prefix /aws/eks/sales-analytics

# Stream audit logs
aws logs tail /aws/eks/sales-analytics-dev/cluster --follow
```

#### Compliance Checks

```bash
# Check encryption status
kubectl get secrets --all-namespaces -o jsonpath='{.items[*].type}'

# Verify RBAC policies
kubectl auth can-i --list --as=system:serviceaccount:tenant-customer:tenant-sa -n tenant-customer

# Check network policies
kubectl get networkpolicies --all-namespaces
```

---

## 🔧 Maintenance

### Regular Maintenance Tasks

#### Weekly Tasks

1. **Update Cluster Components**:
   ```bash
   # Check for available updates
   aws eks describe-cluster --name sales-analytics-dev --query 'cluster.version'
   
   # Update managed add-ons
   aws eks describe-addon-versions --addon-name vpc-cni
   aws eks update-addon --cluster-name sales-analytics-dev --addon-name vpc-cni
   ```

2. **Review Resource Usage**:
   ```bash
   # Generate resource usage report
   kubectl top nodes
   kubectl describe resourcequotas --all-namespaces
   ```

3. **Security Updates**:
   ```bash
   # Update node group AMI
   aws eks update-nodegroup-version \
     --cluster-name sales-analytics-dev \
     --nodegroup-name general-nodes
   ```

#### Monthly Tasks

1. **Backup Verification**:
   ```bash
   # Verify etcd backups (if enabled)
   aws s3 ls s3://your-backup-bucket/etcd-backups/
   
   # Test cluster restore procedure (in dev environment)
   ```

2. **Performance Review**:
   ```bash
   # Analyze cluster metrics
   kubectl top nodes --sort-by=cpu
   kubectl top pods --all-namespaces --sort-by=memory
   
   # Review auto-scaling events
   kubectl get events --sort-by=.metadata.creationTimestamp | grep -i autoscal
   ```

3. **Security Audit**:
   ```bash
   # Run security benchmark
   kubectl run kube-bench --rm -it --image aquasec/kube-bench:latest --restart=Never
   
   # Review RBAC policies
   kubectl get clusterrolebindings
   kubectl get rolebindings --all-namespaces
   ```

### Upgrade Procedures

#### Cluster Version Upgrade

```bash
# Check current version
kubectl version --short

# Plan upgrade
aws eks describe-cluster --name sales-analytics-dev --query 'cluster.version'

# Upgrade control plane
aws eks update-cluster-version \
  --name sales-analytics-dev \
  --kubernetes-version 1.29

# Monitor upgrade
aws eks describe-update \
  --name sales-analytics-dev \
  --update-id <update-id>

# Upgrade node groups after control plane
aws eks update-nodegroup-version \
  --cluster-name sales-analytics-dev \
  --nodegroup-name general-nodes \
  --kubernetes-version 1.29
```

#### Add-on Updates

```bash
# Update VPC CNI
aws eks update-addon \
  --cluster-name sales-analytics-dev \
  --addon-name vpc-cni \
  --addon-version v1.15.0-eksbuild.2

# Update CoreDNS
aws eks update-addon \
  --cluster-name sales-analytics-dev \
  --addon-name coredns \
  --addon-version v1.10.1-eksbuild.4
```

---

## 🚨 Emergency Procedures

### Emergency Response Plan

#### Cluster Outage

1. **Immediate Assessment**:
   ```bash
   # Check cluster status
   aws eks describe-cluster --name sales-analytics-dev --query 'cluster.status'
   
   # Check control plane health
   kubectl get componentstatuses
   
   # Check node status
   kubectl get nodes
   ```

2. **Communication**:
   - Notify stakeholders via incident management system
   - Update status page
   - Set up incident bridge

3. **Mitigation Steps**:
   ```bash
   # If nodes are down, check auto-scaling groups
   aws autoscaling describe-auto-scaling-groups
   
   # Force node replacement if needed
   aws autoscaling terminate-instance-in-auto-scaling-group \
     --instance-id <instance-id> \
     --should-decrement-desired-capacity false
   
   # Scale up healthy node group
   aws eks update-nodegroup-config \
     --cluster-name sales-analytics-dev \
     --nodegroup-name tenant-workloads \
     --scaling-config desiredSize=6
   ```

#### Data Loss Prevention

1. **Immediate Backup**:
   ```bash
   # Backup critical configurations
   kubectl get all --all-namespaces -o yaml > emergency-backup-$(date +%Y%m%d-%H%M).yaml
   
   # Backup persistent volume snapshots
   aws ec2 describe-snapshots --owner-ids self --query 'Snapshots[?StartTime>=`2024-01-01`]'
   ```

2. **Isolate Affected Resources**:
   ```bash
   # Cordon affected nodes
   kubectl cordon <node-name>
   
   # Drain workloads from affected nodes
   kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data
   ```

#### Security Incident

1. **Isolation**:
   ```bash
   # Block external access
   aws ec2 modify-security-group-rules \
     --group-id <security-group-id> \
     --security-group-rules GroupId=<sg-id>,SecurityGroupRuleId=<rule-id>
   
   # Revoke suspicious access
   kubectl delete rolebinding suspicious-binding -n <namespace>
   ```

2. **Investigation**:
   ```bash
   # Check audit logs
   aws logs filter-log-events \
     --log-group-name /aws/eks/sales-analytics-dev/cluster \
     --start-time $(date -d '1 hour ago' +%s)000
   
   # Check for unusual activities
   kubectl get events --sort-by=.metadata.creationTimestamp | tail -50
   ```

### Recovery Procedures

#### Disaster Recovery

1. **Assessment**:
   - Determine scope of failure
   - Identify critical services affected
   - Estimate recovery time

2. **Recovery Steps**:
   ```bash
   # Restore from Terraform state
   cd infrastructure/terraform
   terraform plan -var-file="environments/prod/terraform.tfvars"
   terraform apply
   
   # Restore applications from GitOps
   kubectl apply -f applications/
   
   # Verify data integrity
   kubectl exec -it <database-pod> -- pg_dump > recovery-verification.sql
   ```

3. **Validation**:
   ```bash
   # Run comprehensive tests
   cd infrastructure/scripts
   ./test-eks-cluster.sh
   
   # Verify tenant isolation
   ./test-multi-tenant-isolation.sh
   ```

---

## 📞 Contact Information

### Escalation Matrix

| Severity | Contact | Response Time |
|----------|---------|---------------|
| **Critical** | On-call Engineer | 15 minutes |
| **High** | Platform Team Lead | 1 hour |
| **Medium** | Platform Team | 4 hours |
| **Low** | Platform Team | 24 hours |

### Support Channels

- **Emergency**: +1-XXX-XXX-XXXX
- **Slack**: #platform-alerts
- **Email**: platform-team@company.com
- **Incident Management**: ServiceNow/PagerDuty

---

## 📚 Additional Resources

- [EKS User Guide](https://docs.aws.amazon.com/eks/latest/userguide/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [AWS CLI Reference](https://docs.aws.amazon.com/cli/latest/reference/eks/)
- [kubectl Reference](https://kubernetes.io/docs/reference/kubectl/)
- [Multi-tenancy Best Practices](https://kubernetes.io/docs/concepts/security/multi-tenancy/)

---

**Document Version**: 1.0  
**Last Updated**: December 2024  
**Next Review**: January 2025  
**Owner**: Platform Engineering Team