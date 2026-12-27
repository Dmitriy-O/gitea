ephemeral "random_password" "metrics" {
  length  = 48
  special = false
}

resource "aws_secretsmanager_secret" "metrics" {
  name_prefix             = "${local.secret_prefix}/metrics-"
  recovery_window_in_days = local.recovery_window
  description             = "Private Gitea metrics bearer token."
}

resource "aws_secretsmanager_secret_version" "metrics" {
  secret_id                = aws_secretsmanager_secret.metrics.id
  secret_string_wo         = ephemeral.random_password.metrics.result
  secret_string_wo_version = 1
}
