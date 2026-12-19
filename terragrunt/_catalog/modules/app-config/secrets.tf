ephemeral "random_password" "database" {
  length  = 48
  special = false

  upper   = true
  lower   = true
  numeric = true

  min_upper   = 1
  min_lower   = 1
  min_numeric = 1
}

ephemeral "random_password" "secret_key" {
  length  = 64
  special = false
}

ephemeral "random_password" "internal_token" {
  length  = 64
  special = false
}

ephemeral "random_password" "lfs_jwt_secret" {
  length  = 32
  special = false
}

ephemeral "random_password" "oauth2_jwt_secret" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "database" {
  name_prefix = "${local.secret_prefix}/database-"

  description = "Dedicated Gitea PostgreSQL credentials."

  recovery_window_in_days = local.recovery_window

  tags = {
    Name      = "${local.name_prefix}-database-credentials"
    Component = "application"
  }
}

resource "aws_secretsmanager_secret_version" "database" {
  secret_id = aws_secretsmanager_secret.database.id

  secret_string_wo = jsonencode({
    username = var.database_username
    password = ephemeral.random_password.database.result
  })

  secret_string_wo_version = var.secret_version
}

resource "aws_secretsmanager_secret" "application" {
  name_prefix = "${local.secret_prefix}/security-"

  description = "Shared Gitea application security keys."

  recovery_window_in_days = local.recovery_window

  tags = {
    Name      = "${local.name_prefix}-security"
    Component = "application"
  }
}

resource "aws_secretsmanager_secret_version" "application" {
  secret_id = aws_secretsmanager_secret.application.id

  secret_string_wo = jsonencode({
    secret_key = ephemeral.random_password.secret_key.result

    internal_token = ephemeral.random_password.internal_token.result

    lfs_jwt_secret = base64encode(
      ephemeral.random_password.lfs_jwt_secret.result
    )

    oauth2_jwt_secret = base64encode(
      ephemeral.random_password.oauth2_jwt_secret.result
    )
  })

  secret_string_wo_version = var.secret_version
}
