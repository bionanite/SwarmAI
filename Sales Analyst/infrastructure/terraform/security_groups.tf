# ============================================================================
# Sales Analytics Platform - Security Groups Configuration
# Task 1.1.2: VPC & Network Configuration - Security Groups for Multi-Tenant Services
# ============================================================================

# Application Load Balancer Security Group
resource "aws_security_group" "alb" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-alb-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for Application Load Balancer"

  # HTTP access from internet
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS access from internet
  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-alb-sg"
    Type    = "application-load-balancer"
    Purpose = "internet-facing-load-balancer"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Web Application Security Group (Frontend)
resource "aws_security_group" "web_app" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-web-app-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for web application (React frontend)"

  # HTTP from ALB
  ingress {
    description     = "HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.alb[0].id] : []
  }

  # HTTPS from ALB
  ingress {
    description     = "HTTPS from ALB"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.alb[0].id] : []
  }

  # Custom port for React dev server (development only)
  dynamic "ingress" {
    for_each = var.environment == "dev" ? [1] : []
    content {
      description     = "React dev server"
      from_port       = 3000
      to_port         = 3000
      protocol        = "tcp"
      security_groups = var.enable_security_groups ? [aws_security_group.alb[0].id] : []
    }
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name        = "${local.vpc_name}-web-app-sg"
    Type        = "web-application"
    Purpose     = "frontend-react-application"
    TenantAware = "subdomain-routing"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# API Gateway Security Group (Backend APIs)
resource "aws_security_group" "api_gateway" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-api-gateway-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for API Gateway and backend services"

  # HTTP from web app and ALB
  ingress {
    description     = "HTTP from web app"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.web_app[0].id, aws_security_group.alb[0].id] : []
  }

  # FastAPI default port
  ingress {
    description     = "FastAPI from web app"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.web_app[0].id] : []
  }

  # Health check port
  ingress {
    description     = "Health check"
    from_port       = 8081
    to_port         = 8081
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.alb[0].id] : []
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name        = "${local.vpc_name}-api-gateway-sg"
    Type        = "api-gateway"
    Purpose     = "backend-api-services"
    TenantAware = "jwt-context-isolation"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Database Security Group (PostgreSQL, ClickHouse)
resource "aws_security_group" "database" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-database-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for database services"

  # PostgreSQL from API services
  ingress {
    description     = "PostgreSQL from API services"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.api_gateway[0].id] : []
  }

  # ClickHouse HTTP interface
  ingress {
    description     = "ClickHouse HTTP from API services"
    from_port       = 8123
    to_port         = 8123
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.api_gateway[0].id] : []
  }

  # ClickHouse native interface
  ingress {
    description     = "ClickHouse native from API services"
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.api_gateway[0].id] : []
  }

  # Redis
  ingress {
    description     = "Redis from API services"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.api_gateway[0].id] : []
  }

  # All outbound traffic (for software updates, etc.)
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name            = "${local.vpc_name}-database-sg"
    Type            = "database"
    Purpose         = "multi-tenant-data-storage"
    TenantIsolation = "row-level-security"
    DatabaseTypes   = "postgresql-clickhouse-redis"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# EKS Cluster Security Group
resource "aws_security_group" "eks_cluster" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-eks-cluster-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for EKS cluster control plane"

  # HTTPS for API server
  ingress {
    description = "HTTPS for Kubernetes API"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name        = "${local.vpc_name}-eks-cluster-sg"
    Type        = "eks-cluster"
    Purpose     = "kubernetes-control-plane"
    TenantAware = "namespace-isolation"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# EKS Node Group Security Group
resource "aws_security_group" "eks_nodes" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-eks-nodes-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for EKS worker nodes"

  # Allow nodes to communicate with each other
  ingress {
    description = "Node to node communication"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    self        = true
  }

  # Allow pods to communicate with cluster API server
  ingress {
    description     = "Pod to cluster API"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.eks_cluster[0].id] : []
  }

  # Kubelet API
  ingress {
    description     = "Kubelet API"
    from_port       = 10250
    to_port         = 10250
    protocol        = "tcp"
    security_groups = var.enable_security_groups ? [aws_security_group.eks_cluster[0].id] : []
  }

  # NodePort services
  ingress {
    description = "NodePort services"
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name            = "${local.vpc_name}-eks-nodes-sg"
    Type            = "eks-worker-nodes"
    Purpose         = "kubernetes-worker-nodes"
    TenantWorkloads = "isolated-by-namespace"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Bastion Host Security Group (for secure access)
resource "aws_security_group" "bastion" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-bastion-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for bastion host"

  # SSH access from specified CIDR blocks
  dynamic "ingress" {
    for_each = length(var.allowed_cidr_blocks) > 0 ? var.allowed_cidr_blocks : ["0.0.0.0/0"]
    content {
      description = "SSH access"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-bastion-sg"
    Type    = "bastion-host"
    Purpose = "secure-admin-access"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# MonitoringServices Security Group
resource "aws_security_group" "monitoring" {
  count = var.enable_security_groups ? 1 : 0

  name_prefix = "${local.vpc_name}-monitoring-"
  vpc_id      = aws_vpc.main.id
  description = "Security group for monitoring services (Prometheus, Grafana)"

  # Prometheus
  ingress {
    description = "Prometheus"
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Grafana
  ingress {
    description = "Grafana"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Node Exporter
  ingress {
    description = "Node Exporter"
    from_port   = 9100
    to_port     = 9100
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name          = "${local.vpc_name}-monitoring-sg"
    Type          = "monitoring"
    Purpose       = "prometheus-grafana-monitoring"
    TenantMetrics = "isolated-by-labels"
  })

  lifecycle {
    create_before_destroy = true
  }
}