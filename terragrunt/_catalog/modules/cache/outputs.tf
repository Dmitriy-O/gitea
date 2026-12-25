output "replication_group_id" {
  description = "Valkey replication group ID."
  value       = aws_elasticache_replication_group.this.id
}

output "replication_group_arn" {
  description = "Valkey replication group ARN."
  value       = aws_elasticache_replication_group.this.arn
}

output "primary_endpoint" {
  description = "Primary Valkey endpoint."
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

output "reader_endpoint" {
  description = "Read-only Valkey endpoint."
  value       = aws_elasticache_replication_group.this.reader_endpoint_address
}

output "port" {
  description = "Valkey connection port."
  value       = aws_elasticache_replication_group.this.port
}

output "subnet_group_name" {
  description = "ElastiCache subnet group name."
  value       = aws_elasticache_subnet_group.this.name
}

output "tls_enabled" {
  description = "Whether transport encryption is enabled."
  value       = aws_elasticache_replication_group.this.transit_encryption_enabled
}

output "auth_secret_arn" {
  description = "Secrets Manager ARN containing the Valkey authentication token."
  value       = aws_secretsmanager_secret.auth.arn
}

output "cache_cluster_ids" {
  description = "Individual Valkey member cluster identifiers for monitoring."
  value       = sort(tolist(aws_elasticache_replication_group.this.member_clusters))
}
