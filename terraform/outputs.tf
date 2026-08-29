output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnets" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_app_subnets" {
  description = "Private application subnet IDs"
  value       = module.vpc.private_app_subnet_ids
}

output "isolated_db_subnets" {
  description = "Isolated database subnet IDs"
  value       = module.vpc.isolated_db_subnet_ids
}

output "alb_security_group_id" {
  description = "ALB Security Group ID"
  value       = module.security_groups.alb_security_group_id
}

output "eks_cluster_name" {
  description = "EKS Cluster Name"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS API Server Endpoint"
  value       = module.eks.cluster_endpoint
}

output "eks_oidc_provider_arn" {
  description = "EKS IAM OIDC Provider ARN for IRSA"
  value       = module.eks.oidc_provider_arn
}

output "eks_cluster_role_arn" {
  description = "EKS Cluster IAM Role ARN"
  value       = module.iam.eks_cluster_role_arn
}

output "github_actions_role_arn" {
  description = "GitHub Actions OIDC IAM Role ARN"
  value       = module.iam.github_actions_role_arn
}

output "ecr_repository_urls" {
  description = "ECR Repository URLs"
  value       = module.ecr.repository_urls
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.rds.db_instance_endpoint
}

output "rds_secret_arn" {
  description = "RDS Credentials Secrets Manager ARN"
  value       = module.rds.db_secret_arn
}
