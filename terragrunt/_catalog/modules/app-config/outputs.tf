output "parameter_path" {
  description = "Application SSM parameter namespace."
  value       = local.parameter_path
}

output "parameter_names" {
  description = "Application parameter names."

  value = {
    for key, parameter in aws_ssm_parameter.application :
    key => parameter.name
  }
}

output "database_secret_arn" {
  description = "Dedicated application database secret ARN."

  value = aws_secretsmanager_secret.database.arn

  depends_on = [
    aws_secretsmanager_secret_version.database
  ]
}

output "application_secret_arn" {
  description = "Gitea application security secret ARN."

  value = aws_secretsmanager_secret.application.arn

  depends_on = [
    aws_secretsmanager_secret_version.application
  ]
}

output "application_secret_arns" {
  description = "Secrets available to the Gitea runtime role."

  value = [
    aws_secretsmanager_secret.database.arn,
    aws_secretsmanager_secret.application.arn,
    aws_secretsmanager_secret.metrics.arn
  ]

  depends_on = [
    aws_secretsmanager_secret_version.database,
    aws_secretsmanager_secret_version.application
  ]
}

output "metrics_secret_arn" {
  description = "Secret ARN for authenticated metrics."
  value       = aws_secretsmanager_secret.metrics.arn
  depends_on  = [aws_secretsmanager_secret_version.metrics]
}
