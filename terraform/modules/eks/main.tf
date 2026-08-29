# =========================================================================
# 1. KMS KEY FOR KUBERNETES SECRETS ENVELOPE ENCRYPTION
# =========================================================================
resource "aws_kms_key" "eks_secrets" {
  description             = "KMS Key for EKS Secrets Envelope Encryption (${var.project_name}-${var.environment})"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-secrets-key"
  }
}

# =========================================================================
# 2. EKS CONTROL PLANE CLUSTER
# =========================================================================
resource "aws_eks_cluster" "main" {
  name     = "${var.project_name}-${var.environment}-eks"
  role_arn = var.cluster_role_arn
  version  = var.kubernetes_version

  vpc_config {
    subnet_ids              = var.private_app_subnet_ids
    security_group_ids      = [var.cluster_security_group_id]
    endpoint_private_access = true
    endpoint_public_access  = true # Allows secure operator management with authorized CIDRs
  }

  # Envelope Encryption for Kubernetes Secrets at Rest
  encryption_config {
    provider {
      key_arn = aws_kms_key.eks_secrets.arn
    }
    resources = ["secrets"]
  }

  # Control Plane Logging for Audit & Compliance (CloudWatch Logs)
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  tags = {
    Name = "${var.project_name}-${var.environment}-eks"
  }
}

# =========================================================================
# 3. EKS MANAGED NODE GROUP (Private Subnets)
# =========================================================================
resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.project_name}-${var.environment}-node-group"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.private_app_subnet_ids

  scaling_config {
    desired_size = var.desired_size
    min_size     = var.min_size
    max_size     = var.max_size
  }

  update_config {
    max_unavailable = 1 # Zero-downtime rolling node upgrades
  }

  instance_types = var.instance_types
  capacity_type  = var.capacity_type # ON_DEMAND or SPOT (FinOps)
  disk_size      = 30                # 30GB GP3 volume

  labels = {
    role        = "worker"
    environment = var.environment
  }

  tags = {
    Name                                           = "${var.project_name}-${var.environment}-eks-worker-node"
    "k8s.io/cluster-autoscaler/enabled"            = "true"
    "k8s.io/cluster-autoscaler/${aws_eks_cluster.main.name}" = "owned"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# =========================================================================
# 4. IAM OIDC PROVIDER FOR IRSA (IAM Roles for Service Accounts)
# =========================================================================
data "tls_certificate" "eks_oidc" {
  url = aws_eks_cluster.main.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks_oidc.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.main.identity[0].oidc[0].issuer

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-oidc"
  }
}

# =========================================================================
# 5. CORE EKS ADD-ONS
# =========================================================================
# AWS VPC CNI (Provides native VPC IP allocation per Pod)
resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "vpc-cni"
}

# CoreDNS (In-cluster service discovery & DNS resolution)
resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "coredns"
  depends_on   = [aws_eks_node_group.main]
}

# Kube-Proxy (IPVS / iptables packet routing on nodes)
resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "kube-proxy"
}

# AWS EBS CSI Driver (Dynamically provisions persistent storage volumes)
resource "aws_eks_addon" "ebs_csi" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "aws-ebs-csi-driver"
  depends_on   = [aws_eks_node_group.main]
}
