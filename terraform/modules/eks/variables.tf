variable "project_name" { type = string }
variable "environment" { type = string }
variable "kubernetes_version" { type = string, default = "1.28" }
variable "vpc_id" { type = string }
variable "private_app_subnet_ids" { type = list(string) }
variable "cluster_role_arn" { type = string }
variable "node_role_arn" { type = string }
variable "cluster_security_group_id" { type = string }
variable "node_security_group_id" { type = string }

# Node group configurations
variable "instance_types" {
  type        = list(string)
  description = "EC2 instance types for EKS worker nodes"
  default     = ["t3.medium"]
}

variable "desired_size" {
  type        = number
  description = "Desired number of worker nodes"
  default     = 2
}

variable "min_size" {
  type        = number
  description = "Minimum number of worker nodes"
  default     = 1
}

variable "max_size" {
  type        = number
  description = "Maximum number of worker nodes for autoscaling"
  default     = 5
}

variable "capacity_type" {
  type        = string
  description = "Capacity type: ON_DEMAND or SPOT (SPOT saves up to 70% on compute in non-prod)"
  default     = "ON_DEMAND"
}
