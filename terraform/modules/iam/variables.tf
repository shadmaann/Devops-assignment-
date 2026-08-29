variable "project_name" { type = string }
variable "environment" { type = string }
variable "github_repo" { 
  type        = string 
  description = "GitHub repository formatted as owner/repo for OIDC trust policy"
  default     = "shadmaann/Devops-assignment-"
}
