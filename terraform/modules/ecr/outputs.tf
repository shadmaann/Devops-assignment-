output "repository_urls" {
  description = "URLs of the created ECR repositories"
  value = {
    for idx, repo in aws_ecr_repository.repos : var.repositories[idx] => repo.repository_url
  }
}

output "repository_arns" {
  description = "ARNs of the created ECR repositories"
  value = {
    for idx, repo in aws_ecr_repository.repos : var.repositories[idx] => repo.arn
  }
}
