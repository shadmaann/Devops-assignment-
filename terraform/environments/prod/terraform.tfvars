# =========================================================================
# PRODUCTION ENVIRONMENT CONFIGURATION (High Availability & Zero Downtime)
# =========================================================================
environment         = "prod"
aws_region          = "us-east-1"
project_name        = "cloudops"
vpc_cidr            = "10.0.0.0/16"
single_nat_gateway  = false         # 1 NAT Gateway per AZ (3 total)
db_instance_class   = "db.r6g.large"# Memory optimized Graviton3
db_multi_az         = true          # Multi-AZ automated failover (RPO=0)
db_name             = "cloudops_prod_db"
db_username         = "cloudops_prod_admin"
