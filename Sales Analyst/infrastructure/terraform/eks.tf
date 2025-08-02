# ============================================================================
# Sales Analytics Platform - EKS Cluster Configuration
# Task 1.1.3: EKS Kubernetes Cluster Setup
# Multi-Tenant Kubernetes Infrastructure
# ============================================================================

# Data source for EKS service
data "aws_iam_policy_document" "eks_assume_role_policy" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

# Data source for EKS node group service
data "aws_iam_policy_document" "eks_node_assume_role_policy" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# ============================================================================
# EKS Cluster IAM Role
# ============================================================================

resource "aws_iam_role" "eks_cluster_role" {
  name_prefix        = "${local.vpc_name}-eks-cluster-"
  assume_role_policy = data.aws_iam_policy_document.eks_assume_role_policy.json

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-cluster-role"
    Purpose = "eks-cluster-service-role"
  })
}

# Attach required policies to EKS cluster role
resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks_cluster_role.name
}

resource "aws_iam_role_policy_attachment" "eks_vpc_resource_controller" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
  role       = aws_iam_role.eks_cluster_role.name
}

# ============================================================================
# EKS Node Group IAM Role
# ============================================================================

resource "aws_iam_role" "eks_node_group_role" {
  name_prefix        = "${local.vpc_name}-eks-node-"
  assume_role_policy = data.aws_iam_policy_document.eks_node_assume_role_policy.json

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-node-group-role"
    Purpose = "eks-node-group-service-role"
  })
}

# Attach required policies to EKS node group role
resource "aws_iam_role_policy_attachment" "eks_worker_node_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.eks_node_group_role.name
}

resource "aws_iam_role_policy_attachment" "eks_cni_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.eks_node_group_role.name
}

resource "aws_iam_role_policy_attachment" "eks_container_registry_readonly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.eks_node_group_role.name
}

# Additional policy for CloudWatch agent and monitoring
resource "aws_iam_role_policy_attachment" "eks_cloudwatch_agent" {
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
  role       = aws_iam_role.eks_node_group_role.name
}

# ============================================================================
# Multi-Tenant EKS Cluster
# ============================================================================

resource "aws_eks_cluster" "main" {
  name     = local.vpc_name
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = var.eks_cluster_version

  vpc_config {
    subnet_ids              = concat(aws_subnet.private[*].id, aws_subnet.public[*].id)
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = length(var.allowed_cidr_blocks) > 0 ? var.allowed_cidr_blocks : ["0.0.0.0/0"]
    security_group_ids      = var.enable_security_groups ? [aws_security_group.eks_cluster[0].id] : []
  }

  # Enable logging for security and compliance
  dynamic "enabled_cluster_log_types" {
    for_each = var.enable_eks_cluster_logging ? [1] : []
    content {
      log_types = var.eks_log_types
    }
  }

  # Encryption at rest for multi-tenant security
  encryption_config {
    provider {
      key_arn = aws_kms_key.cluster_encryption.arn
    }
    resources = ["secrets"]
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy,
    aws_iam_role_policy_attachment.eks_vpc_resource_controller,
    aws_cloudwatch_log_group.eks_cluster,
  ]

  tags = merge(local.common_tags, {
    Name     = "${local.vpc_name}-eks-cluster"
    Purpose  = "multi-tenant-kubernetes-cluster"
    Security = "encrypted"
  })
}

# ============================================================================
# KMS Key for EKS Cluster Encryption
# ============================================================================

resource "aws_kms_key" "cluster_encryption" {
  description             = "KMS key for EKS cluster encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-encryption-key"
    Purpose = "eks-cluster-encryption"
  })
}

resource "aws_kms_alias" "cluster_encryption" {
  name          = "alias/${local.vpc_name}-eks-encryption"
  target_key_id = aws_kms_key.cluster_encryption.key_id
}

# ============================================================================
# CloudWatch Log Group for EKS Cluster Logs
# ============================================================================

resource "aws_cloudwatch_log_group" "eks_cluster" {
  count             = var.enable_eks_cluster_logging ? 1 : 0
  name              = "/aws/eks/${local.vpc_name}/cluster"
  retention_in_days = 14

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-cluster-logs"
    Purpose = "eks-cluster-logging"
  })
}

# ============================================================================
# EKS Node Groups for Multi-Tenant Workloads
# ============================================================================

# General purpose node group for system workloads
resource "aws_eks_node_group" "general" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "general-nodes"
  node_role_arn   = aws_iam_role.eks_node_group_role.arn
  subnet_ids      = aws_subnet.private[*].id

  capacity_type  = var.eks_node_capacity_type
  instance_types = var.eks_node_instance_types

  scaling_config {
    desired_size = var.eks_node_desired_size
    max_size     = var.eks_node_max_size
    min_size     = var.eks_node_min_size
  }

  update_config {
    max_unavailable = 1
  }

  # AMI type optimized for EKS
  ami_type = "AL2_x86_64"

  # Launch template for advanced configuration
  launch_template {
    id      = aws_launch_template.eks_nodes.id
    version = aws_launch_template.eks_nodes.latest_version
  }

  # Labels for tenant workload scheduling
  labels = {
    role        = "general"
    environment = var.environment
    workload    = "system"
  }

  # Taints for system workloads (none for general nodes)
  taint = []

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_iam_role_policy_attachment.eks_container_registry_readonly,
  ]

  tags = merge(local.common_tags, {
    Name                = "${local.vpc_name}-general-nodes"
    Purpose             = "general-purpose-workloads"
    NodeGroup           = "general"
    "kubernetes.io/cluster/${local.vpc_name}" = "owned"
  })
}

# Dedicated node group for tenant workloads
resource "aws_eks_node_group" "tenant_workloads" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "tenant-workloads"
  node_role_arn   = aws_iam_role.eks_node_group_role.arn
  subnet_ids      = aws_subnet.private[*].id

  capacity_type  = var.eks_node_capacity_type
  instance_types = ["t3.large", "t3.xlarge"] # Larger instances for tenant workloads

  scaling_config {
    desired_size = max(var.eks_node_desired_size, 2)
    max_size     = var.eks_node_max_size * 2  # Allow more scaling for tenant workloads
    min_size     = max(var.eks_node_min_size, 2)
  }

  update_config {
    max_unavailable = 1
  }

  ami_type = "AL2_x86_64"

  launch_template {
    id      = aws_launch_template.eks_tenant_nodes.id
    version = aws_launch_template.eks_tenant_nodes.latest_version
  }

  # Labels for tenant workload identification
  labels = {
    role        = "tenant-workload"
    environment = var.environment
    workload    = "application"
    tier        = "multi-tenant"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_iam_role_policy_attachment.eks_container_registry_readonly,
  ]

  tags = merge(local.common_tags, {
    Name                = "${local.vpc_name}-tenant-workload-nodes"
    Purpose             = "multi-tenant-application-workloads"
    NodeGroup           = "tenant-workloads"
    "kubernetes.io/cluster/${local.vpc_name}" = "owned"
  })
}

# ============================================================================
# Launch Templates for EKS Nodes
# ============================================================================

# Launch template for general nodes
resource "aws_launch_template" "eks_nodes" {
  name_prefix   = "${local.vpc_name}-eks-general-"
  image_id      = data.aws_ami.eks_worker.id
  instance_type = var.eks_node_instance_types[0]

  vpc_security_group_ids = var.enable_security_groups ? [aws_security_group.eks_nodes[0].id] : []

  user_data = base64encode(templatefile("${path.module}/templates/userdata.sh", {
    cluster_name        = aws_eks_cluster.main.name
    cluster_endpoint    = aws_eks_cluster.main.endpoint
    cluster_ca          = aws_eks_cluster.main.certificate_authority[0].data
    bootstrap_arguments = "--container-runtime containerd"
  }))

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = 50
      volume_type           = "gp3"
      iops                  = 3000
      throughput            = 125
      encrypted             = true
      kms_key_id           = aws_kms_key.cluster_encryption.arn
      delete_on_termination = true
    }
  }

  monitoring {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(local.common_tags, {
      Name      = "${local.vpc_name}-eks-general-node"
      NodeGroup = "general"
    })
  }

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-general-launch-template"
    Purpose = "eks-general-node-launch-template"
  })
}

# Launch template for tenant workload nodes with enhanced specifications
resource "aws_launch_template" "eks_tenant_nodes" {
  name_prefix   = "${local.vpc_name}-eks-tenant-"
  image_id      = data.aws_ami.eks_worker.id
  instance_type = "t3.large"

  vpc_security_group_ids = var.enable_security_groups ? [aws_security_group.eks_nodes[0].id] : []

  user_data = base64encode(templatefile("${path.module}/templates/userdata.sh", {
    cluster_name        = aws_eks_cluster.main.name
    cluster_endpoint    = aws_eks_cluster.main.endpoint
    cluster_ca          = aws_eks_cluster.main.certificate_authority[0].data
    bootstrap_arguments = "--container-runtime containerd --kubelet-extra-args '--node-labels=workload=tenant'"
  }))

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = 100  # Larger storage for tenant workloads
      volume_type           = "gp3"
      iops                  = 4000
      throughput            = 250
      encrypted             = true
      kms_key_id           = aws_kms_key.cluster_encryption.arn
      delete_on_termination = true
    }
  }

  monitoring {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(local.common_tags, {
      Name      = "${local.vpc_name}-eks-tenant-node"
      NodeGroup = "tenant-workloads"
      Workload  = "multi-tenant"
    })
  }

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-tenant-launch-template"
    Purpose = "eks-tenant-workload-launch-template"
  })
}

# ============================================================================
# EKS Optimized AMI Data Source
# ============================================================================

data "aws_ami" "eks_worker" {
  filter {
    name   = "name"
    values = ["amazon-eks-node-${var.eks_cluster_version}-v*"]
  }

  most_recent = true
  owners      = ["602401143452"] # Amazon EKS AMI Account ID
}

# ============================================================================
# EKS Add-ons for Enhanced Functionality
# ============================================================================

# AWS VPC CNI add-on for pod networking
resource "aws_eks_addon" "vpc_cni" {
  count                       = var.enable_eks_addons ? 1 : 0
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "vpc-cni"
  addon_version               = data.aws_eks_addon_version.vpc_cni[0].version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-vpc-cni-addon"
    Purpose = "eks-networking-addon"
  })

  depends_on = [
    aws_eks_node_group.general,
  ]
}

# CoreDNS add-on for DNS resolution
resource "aws_eks_addon" "coredns" {
  count                       = var.enable_eks_addons ? 1 : 0
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "coredns"
  addon_version               = data.aws_eks_addon_version.coredns[0].version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-coredns-addon"
    Purpose = "eks-dns-addon"
  })

  depends_on = [
    aws_eks_node_group.general,
  ]
}

# kube-proxy add-on for networking
resource "aws_eks_addon" "kube_proxy" {
  count                       = var.enable_eks_addons ? 1 : 0
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "kube-proxy"
  addon_version               = data.aws_eks_addon_version.kube_proxy[0].version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-kube-proxy-addon"
    Purpose = "eks-proxy-addon"
  })

  depends_on = [
    aws_eks_node_group.general,
  ]
}

# AWS EBS CSI Driver for persistent storage
resource "aws_eks_addon" "ebs_csi_driver" {
  count                       = var.enable_eks_addons ? 1 : 0
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "aws-ebs-csi-driver"
  addon_version               = data.aws_eks_addon_version.ebs_csi[0].version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
  service_account_role_arn    = aws_iam_role.ebs_csi_driver[0].arn

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-ebs-csi-addon"
    Purpose = "eks-storage-addon"
  })

  depends_on = [
    aws_eks_node_group.general,
  ]
}

# ============================================================================
# Data Sources for Add-on Versions
# ============================================================================

data "aws_eks_addon_version" "vpc_cni" {
  count              = var.enable_eks_addons ? 1 : 0
  addon_name         = "vpc-cni"
  kubernetes_version = aws_eks_cluster.main.version
  most_recent        = true
}

data "aws_eks_addon_version" "coredns" {
  count              = var.enable_eks_addons ? 1 : 0
  addon_name         = "coredns"
  kubernetes_version = aws_eks_cluster.main.version
  most_recent        = true
}

data "aws_eks_addon_version" "kube_proxy" {
  count              = var.enable_eks_addons ? 1 : 0
  addon_name         = "kube-proxy"
  kubernetes_version = aws_eks_cluster.main.version
  most_recent        = true
}

data "aws_eks_addon_version" "ebs_csi" {
  count              = var.enable_eks_addons ? 1 : 0
  addon_name         = "aws-ebs-csi-driver"
  kubernetes_version = aws_eks_cluster.main.version
  most_recent        = true
}

# ============================================================================
# IAM Role for EBS CSI Driver
# ============================================================================

resource "aws_iam_role" "ebs_csi_driver" {
  count = var.enable_eks_addons ? 1 : 0
  name  = "${local.vpc_name}-ebs-csi-driver-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRoleWithWebIdentity"
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.eks[0].arn
        }
        Condition = {
          StringEquals = {
            "${replace(aws_iam_openid_connect_provider.eks[0].url, "https://", "")}:sub": "system:serviceaccount:kube-system:ebs-csi-controller-sa"
            "${replace(aws_iam_openid_connect_provider.eks[0].url, "https://", "")}:aud": "sts.amazonaws.com"
          }
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-ebs-csi-driver-role"
    Purpose = "eks-ebs-csi-service-account-role"
  })
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver" {
  count      = var.enable_eks_addons ? 1 : 0
  policy_arn = "arn:aws:iam::aws:policy/service-role/Amazon_EBS_CSI_DriverPolicy"
  role       = aws_iam_role.ebs_csi_driver[0].name
}

# ============================================================================
# OIDC Identity Provider for EKS Service Accounts
# ============================================================================

data "tls_certificate" "eks" {
  count = var.enable_eks_addons ? 1 : 0
  url   = aws_eks_cluster.main.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks" {
  count           = var.enable_eks_addons ? 1 : 0
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks[0].certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.main.identity[0].oidc[0].issuer

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-eks-oidc-provider"
    Purpose = "eks-service-account-authentication"
  })
}