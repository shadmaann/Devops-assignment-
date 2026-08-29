variable "project_name" { type = string }
variable "environment" { type = string }
variable "isolated_db_subnet_ids" { type = list(string) }
variable "rds_security_group_id" { type = string }
variable "instance_class" { type = string, default = "db.t3.micro" }
variable "allocated_storage" { type = number, default = 20 }
variable "max_allocated_storage" { type = number, default = 100 }
variable "db_name" { type = string, default = "cloudops_db" }
variable "db_username" { type = string, default = "cloudops_admin" }
variable "multi_az" { type = bool, default = false }
variable "backup_retention_period" { type = number, default = 7 }
