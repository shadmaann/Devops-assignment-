output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "IDs of the private application subnets"
  value       = aws_subnet.private_app[*].id
}

output "isolated_db_subnet_ids" {
  description = "IDs of the isolated database subnets"
  value       = aws_subnet.isolated_db[*].id
}

output "nat_gateway_ids" {
  description = "IDs of the created NAT Gateways"
  value       = aws_nat_gateway.nat[*].id
}
