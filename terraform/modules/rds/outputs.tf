output "db_instance_endpoint" {
  description = "Connection endpoint for the RDS PostgreSQL database"
  value       = aws_db_instance.postgres.endpoint
}

output "db_instance_address" {
  description = "Hostname of the RDS PostgreSQL database"
  value       = aws_db_instance.postgres.address
}

output "db_instance_port" {
  description = "Port for the RDS PostgreSQL database"
  value       = aws_db_instance.postgres.port
}

output "db_name" {
  description = "Name of the initial database"
  value       = aws_db_instance.postgres.db_name
}

output "db_secret_arn" {
  description = "ARN of the AWS Secrets Manager secret holding master DB credentials"
  value       = aws_secretsmanager_secret.db_credentials.arn
}
