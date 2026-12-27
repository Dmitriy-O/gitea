ephemeral "random_password" "auth" {
  length      = 48
  special     = false
  upper       = true
  lower       = true
  numeric     = true
  min_upper   = 1
  min_lower   = 1
  min_numeric = 1
}

resource "aws_secretsmanager_secret" "auth" {
  name_prefix = "${var.project_name}/${var.environment}/valkey/auth-"

  description = "Authentication token for Gitea Valkey."

  recovery_window_in_days = var.environment == "prod" ? 30 : 7

  tags = {
    Name = "${local.cache_name}-auth"
  }
}

resource "aws_secretsmanager_secret_version" "auth" {
  secret_id = aws_secretsmanager_secret.auth.id

  secret_string_wo         = ephemeral.random_password.auth.result
  secret_string_wo_version = var.auth_token_version
}

ephemeral "aws_secretsmanager_secret_version" "auth" {
  count = var.ci_preview ? 0 : 1

  secret_id = aws_secretsmanager_secret_version.auth.secret_id

  depends_on = [
    aws_secretsmanager_secret_version.auth
  ]
}
