variable "project_name" { type = string }
variable "environment" { type = string }
variable "repositories" {
  type        = list(string)
  description = "List of ECR repository names to create"
  default     = ["cloudops-backend", "cloudops-frontend"]
}
