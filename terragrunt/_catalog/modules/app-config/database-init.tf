locals {
  db_init_name = "${local.name_prefix}-database-init"
  db_init_hash = sha256(join("", [
    filesha256("${path.module}/database/package.py"),
    filesha256("${path.module}/database/initialize.py"),
  ]))
}

resource "terraform_data" "package" {
  triggers_replace = local.db_init_hash
  provisioner "local-exec" {
    command = "python3 database/package.py"
  }
}

resource "aws_lambda_function" "database" {
  function_name    = local.db_init_name
  filename         = "database-init.zip"
  source_code_hash = base64sha256(local.db_init_hash)
  handler          = "initialize.handler"
  runtime          = "python3.12"
  memory_size      = 256
  timeout          = 90
  role             = aws_iam_role.database.arn

  vpc_config {
    subnet_ids         = var.application_subnets
    security_group_ids = [var.application_sg]
  }

  environment {
    variables = {
      DB_HOST    = var.database_address
      MASTER_ARN = var.master_secret_arn
      APP_ARN    = aws_secretsmanager_secret.database.arn
    }
  }

  depends_on = [terraform_data.package, aws_iam_role_policy.database]
}

resource "aws_lambda_invocation" "database" {
  function_name = aws_lambda_function.database.function_name
  input         = jsonencode({})
  triggers = {
    code    = local.db_init_hash
    db      = var.master_secret_arn
    host    = var.database_address
    version = aws_secretsmanager_secret_version.database.version_id
  }

  lifecycle {
    postcondition {
      condition     = try(jsondecode(self.result).ready, false)
      error_message = "PostgreSQL role and schema verification failed."
    }
  }
}
