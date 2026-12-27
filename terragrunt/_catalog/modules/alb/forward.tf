locals {
  forwarder = "${local.name_prefix}-alb-access"
}

resource "aws_cloudwatch_log_group" "access" {
  name              = "/${var.project_name}/${var.environment}/access"
  retention_in_days = local.retention
}

resource "aws_iam_role" "forwarder" {
  name                 = local.forwarder
  permissions_boundary = var.environment == "dev" ? "arn:aws:iam::${local.account_id}:policy/gitea-dev-access-boundary" : null
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "forwarder" {
  role = aws_iam_role.forwarder.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = "s3:GetObject"
        Effect   = "Allow"
        Resource = "${aws_s3_bucket.logs.arn}/AWSLogs/${local.account_id}/*"
      },
      {
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Effect   = "Allow"
        Resource = "${aws_cloudwatch_log_group.access.arn}:*"
      }
    ]
  })
}

data "archive_file" "forwarder" {
  type        = "zip"
  source_file = "${path.module}/forward.py"
  output_path = "${path.module}/forward.zip"
}

resource "aws_lambda_function" "forwarder" {
  function_name    = local.forwarder
  role             = aws_iam_role.forwarder.arn
  filename         = data.archive_file.forwarder.output_path
  source_code_hash = data.archive_file.forwarder.output_base64sha256
  runtime          = "python3.12"
  handler          = "forward.handler"
  timeout          = 120
  memory_size      = 256
  depends_on       = [aws_iam_role_policy.forwarder]

  logging_config {
    log_format = "Text"
    log_group  = aws_cloudwatch_log_group.access.name
  }
}

resource "aws_lambda_permission" "logs" {
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.forwarder.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.logs.arn
  source_account = local.account_id
}

resource "aws_s3_bucket_notification" "logs" {
  bucket = aws_s3_bucket.logs.id
  lambda_function {
    lambda_function_arn = aws_lambda_function.forwarder.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "AWSLogs/${local.account_id}/"
    filter_suffix       = ".log.gz"
  }
  depends_on = [aws_lambda_permission.logs]
}
