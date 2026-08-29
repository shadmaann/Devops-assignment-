# =========================================================================
# ECR REPOSITORIES WITH VULNERABILITY SCANNING & LIFECYCLE MANAGEMENT
# =========================================================================
resource "aws_ecr_repository" "repos" {
  count                = length(var.repositories)
  name                 = "${var.project_name}-${var.repositories[count.index]}"
  image_tag_mutability = "MUTABLE"

  # DevSecOps: Automated CVE Vulnerability Scan on Image Push
  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name = "${var.project_name}-${var.repositories[count.index]}"
  }
}

# Lifecycle Policy: Retain only the last 15 tagged images & expire untagged images after 7 days
resource "aws_ecr_lifecycle_policy" "lifecycle" {
  count      = length(var.repositories)
  repository = aws_ecr_repository.repos[count.index].name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Keep only the latest 15 production images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "prod", "release", "commit"]
          countType     = "imageCountMoreThan"
          countNumber   = 15
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
