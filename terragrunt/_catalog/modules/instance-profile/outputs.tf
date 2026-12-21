output "role_name" {
  description = "EC2 runtime IAM role name."
  value       = aws_iam_role.this.name
}

output "role_arn" {
  description = "EC2 runtime IAM role ARN."
  value       = aws_iam_role.this.arn
}

output "instance_profile_name" {
  description = "EC2 instance profile name."
  value       = aws_iam_instance_profile.this.name
}

output "instance_profile_arn" {
  description = "EC2 instance profile ARN."
  value       = aws_iam_instance_profile.this.arn
}

output "parameter_path" {
  description = "Application SSM parameter namespace."
  value       = local.parameter_path
}

output "log_group_names" {
  description = "CloudWatch log groups allowed for the instance."
  value       = local.log_group_names
}

output "metric_namespace" {
  description = "CloudWatch metrics namespace."
  value       = local.metric_namespace
}

output "log_group_arns" {
  description = "Application CloudWatch log group ARNs."

  value = {
    for name, group in aws_cloudwatch_log_group.application :
    name => group.arn
  }
}

output "log_retention_days" {
  description = "Configured CloudWatch log retention period."
  value       = var.environment == "prod" ? 30 : 7
}
