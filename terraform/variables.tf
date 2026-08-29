variable "aws_region" {
  type        = string
  description = "AWS deployment region"
  default     = "us-east-1"
}

variable "environment" {
  type        = string
  description = "Deployment environment (dev, staging, prod)"
  default     = "dev"
}

variable "project_name" {
  type        = string
  description = "Name of the project used for resource naming"
  default     = "cloudops"
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR block"
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  type        = list(string)
  description = "List of Availability Zones to deploy into"
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for public subnets (ALBs & NAT)"
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_app_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for private app subnets (EKS Worker Nodes)"
  default     = ["10.0.10.0/24", "10.0.20.0/24", "10.0.30.0/24"]
}

variable "isolated_db_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for isolated DB subnets (RDS PostgreSQL)"
  default     = ["10.0.100.0/24", "10.0.200.0/24", "10.0.300.0/24"]
}

variable "single_nat_gateway" {
  type        = bool
  description = "Use a single NAT Gateway for cost savings in dev/staging (true) or 1 per AZ in prod (false)"
  default     = true
}

variable "db_instance_class" {
  type        = string
  description = "RDS PostgreSQL instance type"
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  type        = bool
  description = "Enable Multi-AZ failover for RDS (true for prod, false for dev)"
  default     = false
}

variable "db_name" {
  type        = string
  description = "PostgreSQL initial database name"
  default     = "cloudops_db"
}

variable "db_username" {
  type        = string
  description = "Master username for PostgreSQL database"
  default     = "cloudops_admin"
}
