# =========================================================================
# DEVELOPMENT ENVIRONMENT CONFIGURATION (Cost Optimized)
# =========================================================================
environment         = "dev"
aws_region          = "us-east-1"
project_name        = "cloudops"
vpc_cidr            = "10.0.0.0/16"
single_nat_gateway  = true          # Save $65/mo with 1 shared NAT
db_instance_class   = "db.t3.micro" # Free-tier eligible / low cost
db_multi_az         = false         # Single AZ for Dev
db_name             = "cloudops_dev_db"
db_username         = "cloudops_dev_admin"
