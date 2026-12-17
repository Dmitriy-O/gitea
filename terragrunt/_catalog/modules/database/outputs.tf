output "database_identifier" {
  description = "RDS instance identifier."
  value       = aws_db_instance.this.identifier
}

output "database_arn" {
  description = "RDS instance ARN."
  value       = aws_db_instance.this.arn
}

output "database_address" {
  description = "PostgreSQL DNS hostname."
  value       = aws_db_instance.this.address
}

output "database_endpoint" {
  description = "PostgreSQL hostname and port."
  value       = aws_db_instance.this.endpoint
}

output "database_port" {
  description = "PostgreSQL port."
  value       = aws_db_instance.this.port
}

output "database_name" {
  description = "Gitea database name."
  value       = aws_db_instance.this.db_name
}

output "master_secret_arn" {
  description = "ARN of the RDS-managed master secret."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}

output "database_subnet_group" {
  description = "Database subnet group name."
  value       = aws_db_subnet_group.this.name
}
