# 🏗️ VPC Network Architecture Documentation

## Overview

This document describes the VPC (Virtual Private Cloud) infrastructure for the Sales Analytics Platform, implementing a secure, scalable, and multi-tenant network architecture on AWS.

## Architecture Summary

The VPC infrastructure provides:
- **Multi-tenant isolation** at the network level
- **High availability** across 3 Availability Zones
- **Security through defense in depth** with multiple layers
- **Cost optimization** features for different environments
- **Compliance ready** monitoring and audit capabilities

## Network Topology

```
┌─────────────────────────────────────────────────────────────────┐
│                           Internet                              │
└─────────────────────────┬───────────────────────────────────────┘
                          │
                          │
┌─────────────────────────┴───────────────────────────────────────┐
│                  Internet Gateway                               │
└─────────────────────────┬───────────────────────────────────────┘
                          │
    ┌─────────────────────┼─────────────────────┐
    │                     │                     │
    │  AZ-1               │  AZ-2               │  AZ-3
    │                     │                     │
┌───▼────┐           ┌───▼────┐           ┌───▼────┐
│Public  │           │Public  │           │Public  │
│Subnet  │           │Subnet  │           │Subnet  │
│        │           │        │           │        │
│10.0.1.0│           │10.0.2.0│           │10.0.3.0│
│   /24  │           │   /24  │           │   /24  │
└───┬────┘           └───┬────┘           └───┬────┘
    │                    │                    │
    │ NAT GW             │ NAT GW             │ NAT GW
    │                    │                    │
┌───▼────┐           ┌───▼────┐           ┌───▼────┐
│Private │           │Private │           │Private │
│Subnet  │           │Subnet  │           │Subnet  │
│        │           │        │           │        │
│10.0.10.│           │10.0.11.│           │10.0.12.│
│   0/24 │           │   0/24 │           │   0/24 │
└───┬────┘           └───┬────┘           └───┬────┘
    │                    │                    │
    │                    │                    │
┌───▼────┐           ┌───▼────┐           ┌───▼────┐
│Database│           │Database│           │Database│
│Subnet  │           │Subnet  │           │Subnet  │
│        │           │        │           │        │
│10.0.20.│           │10.0.21.│           │10.0.22.│
│   0/24 │           │   0/24 │           │   0/24 │
└────────┘           └────────┘           └────────┘
```

## Subnet Strategy

### Public Subnets (Internet-facing)
- **Purpose**: Load balancers, bastion hosts, NAT gateways
- **CIDR**: 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
- **Internet Access**: Direct via Internet Gateway
- **Use Cases**:
  - Application Load Balancer (ALB)
  - Network Load Balancer (NLB)
  - Bastion hosts for secure access
  - NAT Gateways for outbound traffic

### Private Subnets (Application tier)
- **Purpose**: Application workloads, EKS nodes, backend services
- **CIDR**: 10.0.10.0/24, 10.0.11.0/24, 10.0.12.0/24
- **Internet Access**: Outbound only via NAT Gateway
- **Use Cases**:
  - EKS worker nodes
  - FastAPI backend services
  - React frontend containers
  - Redis cache instances
  - Data processing services

### Database Subnets (Data tier)
- **Purpose**: RDS, ClickHouse, persistent storage
- **CIDR**: 10.0.20.0/24, 10.0.21.0/24, 10.0.22.0/24
- **Internet Access**: None (isolated)
- **Use Cases**:
  - PostgreSQL RDS instances
  - ClickHouse analytics database
  - ElastiCache for Redis
  - EFS for shared storage

## Security Groups

### ALB Security Group
```yaml
Name: sales-analytics-{env}-alb-sg
Purpose: Application Load Balancer security
Inbound:
  - Port 80 (HTTP): 0.0.0.0/0
  - Port 443 (HTTPS): 0.0.0.0/0
Outbound:
  - All traffic: 0.0.0.0/0
```

### Web Application Security Group
```yaml
Name: sales-analytics-{env}-web-app-sg
Purpose: Frontend React application
Inbound:
  - Port 80: From ALB SG
  - Port 443: From ALB SG
  - Port 3000: From ALB SG (dev only)
Outbound:
  - All traffic: 0.0.0.0/0
```

### API Gateway Security Group
```yaml
Name: sales-analytics-{env}-api-gateway-sg
Purpose: Backend API services
Inbound:
  - Port 8000: From Web App SG, ALB SG
  - Port 8080: From Web App SG
  - Port 8081: From ALB SG (health checks)
Outbound:
  - All traffic: 0.0.0.0/0
```

### Database Security Group
```yaml
Name: sales-analytics-{env}-database-sg
Purpose: Database services
Inbound:
  - Port 5432 (PostgreSQL): From API Gateway SG
  - Port 8123 (ClickHouse HTTP): From API Gateway SG
  - Port 9000 (ClickHouse Native): From API Gateway SG
  - Port 6379 (Redis): From API Gateway SG
Outbound:
  - All traffic: 0.0.0.0/0
```

### EKS Security Groups
```yaml
EKS Cluster SG:
  Purpose: Kubernetes control plane
  Inbound:
    - Port 443: From VPC CIDR
  
EKS Nodes SG:
  Purpose: Kubernetes worker nodes
  Inbound:
    - Port 0-65535: Self-reference
    - Port 443: From EKS Cluster SG
    - Port 10250: From EKS Cluster SG
    - Port 30000-32767: From VPC CIDR
```

## Multi-Tenancy Implementation

### Network-Level Isolation
- **Logical Isolation**: Default approach using security groups and RLS
- **Subnet Segmentation**: Separate subnets for different tiers
- **Security Group Rules**: Restrict traffic between components
- **VPC Endpoints**: Secure access to AWS services

### Tenant-Aware Features
- **Subdomain Routing**: tenant.salesanalytics.com
- **Load Balancer Rules**: Route based on Host header
- **Network ACLs**: Additional layer of security (optional)
- **Flow Logs**: Tenant context in network monitoring

## High Availability Design

### Multi-AZ Deployment
- **3 Availability Zones**: us-west-2a, us-west-2b, us-west-2c
- **NAT Gateway per AZ**: Eliminates single point of failure
- **Database Multi-AZ**: RDS with automatic failover
- **Load Balancer**: Cross-AZ distribution

### Fault Tolerance
- **Redundant NAT Gateways**: One per AZ for production
- **Database Subnets**: Isolated for RDS Multi-AZ
- **EKS Node Groups**: Spread across multiple AZs
- **Auto Scaling**: Based on demand and health checks

## Security Features

### Network Security
- **Defense in Depth**: Multiple security layers
- **Principle of Least Privilege**: Minimal required access
- **Network Segmentation**: Clear separation of tiers
- **Encrypted Communication**: TLS for all external traffic

### Monitoring and Compliance
- **VPC Flow Logs**: All network traffic logged
- **CloudTrail**: API calls audited
- **CloudWatch Alarms**: Automated threat detection
- **Security Group Analysis**: Regular access reviews

### Access Control
- **Bastion Host**: Secure administrative access
- **No Direct Internet**: Private resources isolated
- **VPC Endpoints**: Secure AWS service access
- **SSH Key Management**: Secure key distribution

## VPC Endpoints

### Gateway Endpoints
- **S3**: Secure access to object storage
- **DynamoDB**: NoSQL database access

### Interface Endpoints (Future)
- **ECR**: Container registry access
- **EKS**: Kubernetes API access
- **STS**: Token service access
- **KMS**: Key management access

## Cost Optimization

### Environment-Based Configuration
```yaml
Development:
  - Single NAT Gateway: Cost savings
  - Smaller instance types: t3.micro for testing
  - Shorter log retention: 7 days
  - Minimal monitoring: Basic CloudWatch

Production:
  - Multiple NAT Gateways: High availability
  - Appropriate sizing: Based on load testing
  - Extended retention: 90 days
  - Enhanced monitoring: Detailed metrics
```

### Cost Control Features
- **VPC Endpoints**: Reduce NAT Gateway traffic
- **Instance Scheduling**: Auto-shutdown for dev environments
- **Reserved Instances**: Long-term cost savings
- **Spot Instances**: For non-critical workloads

## Deployment Guide

### Prerequisites
1. AWS CLI configured with appropriate permissions
2. Terraform 1.0+ installed
3. jq for JSON parsing
4. SSH key pair for testing

### Deployment Steps

#### 1. Plan Deployment
```bash
cd infrastructure/scripts
./deploy-vpc.sh dev plan
```

#### 2. Apply Infrastructure
```bash
./deploy-vpc.sh dev apply
```

#### 3. Test Connectivity
```bash
./deploy-vpc.sh dev test
```

#### 4. Verify Deployment
```bash
./deploy-vpc.sh dev status
```

### Environment-Specific Deployment

#### Development Environment
```bash
# Cost-optimized configuration
./deploy-vpc.sh dev apply

# Features:
# - Single NAT Gateway
# - Basic monitoring
# - Permissive security (for testing)
# - 7-day log retention
```

#### Production Environment
```bash
# High-availability configuration
./deploy-vpc.sh prod apply

# Features:
# - NAT Gateway per AZ
# - Enhanced monitoring
# - Strict security rules
# - 90-day log retention
```

## Monitoring and Alerting

### VPC Flow Logs
```yaml
Log Group: /aws/vpc/flowlogs/sales-analytics-{env}-vpc
Retention: 14 days (dev), 90 days (prod)
Format: Standard VPC Flow Logs
Monitoring: CloudWatch Log Insights
```

### Key Metrics
- **Rejected Traffic**: Unusual security events
- **NAT Gateway Bandwidth**: Cost and performance
- **VPC Endpoint Usage**: Cost optimization
- **Cross-AZ Traffic**: Data transfer costs

### Alerts
- **High Rejected Traffic**: >100 rejected connections in 5 minutes
- **NAT Gateway Errors**: Any NAT Gateway failures
- **Security Group Changes**: Unauthorized modifications
- **Unusual Traffic Patterns**: Anomaly detection

## Troubleshooting

### Common Issues

#### Connectivity Problems
```bash
# Check security groups
aws ec2 describe-security-groups --group-ids sg-xxxxxx

# Verify route tables
aws ec2 describe-route-tables --filters "Name=vpc-id,Values=vpc-xxxxxx"

# Test network ACLs
aws ec2 describe-network-acls --filters "Name=vpc-id,Values=vpc-xxxxxx"
```

#### NAT Gateway Issues
```bash
# Check NAT Gateway status
aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=vpc-xxxxxx"

# Verify Elastic IP associations
aws ec2 describe-addresses --filters "Name=domain,Values=vpc"
```

#### DNS Resolution
```bash
# Verify VPC DNS settings
aws ec2 describe-vpcs --vpc-ids vpc-xxxxxx --query 'Vpcs[0].{DnsHostnames:EnableDnsHostnames,DnsSupport:EnableDnsSupport}'
```

### Performance Optimization

#### Network Performance
- **Enhanced Networking**: Enabled on supported instances
- **Placement Groups**: For high-performance computing
- **Instance Types**: Network-optimized for data-intensive workloads
- **Bandwidth Monitoring**: CloudWatch network metrics

## Compliance Considerations

### Data Protection
- **Encryption in Transit**: TLS 1.3 for all external communication
- **Network Isolation**: Tenant data separation
- **Audit Logging**: Complete network activity logging
- **Access Controls**: Principle of least privilege

### Regulatory Compliance
- **GDPR**: Data residency and privacy controls
- **SOC 2**: Security and availability controls
- **HIPAA**: Healthcare data protection (if applicable)
- **PCI DSS**: Payment data security (if applicable)

## Disaster Recovery

### Backup Strategy
- **Infrastructure as Code**: Complete environment recreation
- **Configuration Backup**: Terraform state management
- **Network Topology**: Documented and version controlled
- **Security Policies**: Automated deployment

### Recovery Procedures
1. **Terraform State Recovery**: From S3 backend
2. **Network Recreation**: Using IaC templates
3. **Security Group Restoration**: Automated deployment
4. **Connectivity Verification**: Automated testing

## Future Enhancements

### Planned Improvements
- **VPC Peering**: Cross-region connectivity
- **Transit Gateway**: Hub-and-spoke architecture
- **PrivateLink**: Service-to-service connectivity
- **Network Firewall**: Advanced threat protection

### Scalability Considerations
- **Additional Subnets**: As tenant count grows
- **Cross-Region**: Global expansion capability
- **Bandwidth Scaling**: Increased NAT Gateway capacity
- **Security Automation**: Advanced threat detection

---

**Document Version**: 1.0  
**Last Updated**: $(date)  
**Task**: 1.1.2 VPC & Network Configuration  
**Status**: Implementation Complete ✅