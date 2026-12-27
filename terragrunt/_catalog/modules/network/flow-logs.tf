locals {
  production = var.environment == "prod" ? { prod = true } : {}
}

resource "aws_cloudwatch_log_group" "flow" {
  for_each          = local.production
  name              = "/${var.project_name}/${var.environment}/vpc"
  retention_in_days = 30
}

resource "aws_iam_role" "flow" {
  for_each = local.production
  name     = "${local.name_prefix}-flow-logs"

  permissions_boundary = "arn:aws:iam::047472448571:policy/gitea-prod-flow-boundary"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
      Condition = { StringEquals = { "aws:SourceAccount" = aws_vpc.this.owner_id } }
    }]
  })
}

resource "aws_iam_role_policy" "flow" {
  for_each = local.production
  role     = aws_iam_role.flow[each.key].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
      Resource = "${aws_cloudwatch_log_group.flow[each.key].arn}:*"
    }]
  })
}

resource "aws_flow_log" "this" {
  for_each        = local.production
  vpc_id          = aws_vpc.this.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow[each.key].arn
  log_destination = aws_cloudwatch_log_group.flow[each.key].arn
  depends_on      = [aws_iam_role_policy.flow]
}
