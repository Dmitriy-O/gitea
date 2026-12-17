output "security_group_ids" {
  description = "Security group IDs by component."

  value = {
    for name, sg in aws_security_group.this :
    name => sg.id
  }
}

output "alb_security_group_id" {
  description = "Application Load Balancer security group ID."
  value       = aws_security_group.this["alb"].id
}

output "application_security_group_id" {
  description = "Gitea application security group ID."
  value       = aws_security_group.this["app"].id
}

output "database_security_group_id" {
  description = "PostgreSQL security group ID."
  value       = aws_security_group.this["database"].id
}

output "redis_security_group_id" {
  description = "Valkey security group ID."
  value       = aws_security_group.this["redis"].id
}

output "efs_security_group_id" {
  description = "EFS security group ID."
  value       = aws_security_group.this["efs"].id
}
