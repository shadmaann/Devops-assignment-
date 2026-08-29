# =========================================================================
# CLOUDOPS CORE — ROOT TERRAFORM ORCHESTRATION
# =========================================================================

# 1. VPC & Networking Module
module "vpc" {
  source                   = "./modules/vpc"
  project_name             = var.project_name
  environment              = var.environment
  vpc_cidr                 = var.vpc_cidr
  availability_zones       = var.availability_zones
  public_subnet_cidrs      = var.public_subnet_cidrs
  private_app_subnet_cidrs = var.private_app_subnet_cidrs
  isolated_db_subnet_cidrs = var.isolated_db_subnet_cidrs
  single_nat_gateway       = var.single_nat_gateway
  cluster_name             = "${var.project_name}-${var.environment}-eks"
}

# 2. Security Groups Module
module "security_groups" {
  source       = "./modules/security-groups"
  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
}

# 3. IAM & OIDC Provider Module
module "iam" {
  source       = "./modules/iam"
  project_name = var.project_name
  environment  = var.environment
}

# 4. ECR Container Repositories Module
module "ecr" {
  source       = "./modules/ecr"
  project_name = var.project_name
  environment  = var.environment
  repositories = ["backend", "frontend"]
}

# 5. AWS EKS Kubernetes Cluster Module
module "eks" {
  source                    = "./modules/eks"
  project_name              = var.project_name
  environment               = var.environment
  vpc_id                    = module.vpc.vpc_id
  private_app_subnet_ids    = module.vpc.private_app_subnet_ids
  cluster_role_arn          = module.iam.eks_cluster_role_arn
  node_role_arn             = module.iam.eks_nodes_role_arn
  cluster_security_group_id = module.security_groups.eks_cluster_security_group_id
  node_security_group_id    = module.security_groups.eks_nodes_security_group_id
  instance_types            = ["t3.medium"]
  desired_size              = 2
  min_size                  = 1
  max_size                  = 4
  capacity_type             = var.environment == "prod" ? "ON_DEMAND" : "SPOT"
}

# 6. RDS PostgreSQL Database Module
module "rds" {
  source                 = "./modules/rds"
  project_name           = var.project_name
  environment            = var.environment
  isolated_db_subnet_ids = module.vpc.isolated_db_subnet_ids
  rds_security_group_id  = module.security_groups.rds_security_group_id
  instance_class         = var.db_instance_class
  multi_az               = var.db_multi_az
  db_name                = var.db_name
  db_username            = var.db_username
}
