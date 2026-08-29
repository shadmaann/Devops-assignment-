output "eks_cluster_role_arn" {
  description = "ARN of the EKS Cluster IAM Role"
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_nodes_role_arn" {
  description = "ARN of the EKS Worker Nodes IAM Role"
  value       = aws_iam_role.eks_nodes.arn
}

output "github_actions_role_arn" {
  description = "ARN of the IAM Role assumed by GitHub Actions via OIDC"
  value       = aws_iam_role.github_actions.arn
}
