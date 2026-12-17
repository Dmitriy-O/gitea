locals {
  log_group_names = [
    "/${var.project_name}/${var.environment}/application",
    "/${var.project_name}/${var.environment}/bootstrap",
    "/${var.project_name}/${var.environment}/system"
  ]

  log_group_arns = [
    for name in local.log_group_names :
    "arn:${local.partition}:logs:${local.region}:${local.account_id}:log-group:${name}"
  ]

  metric_namespace = "Gitea/${var.environment}"
}

data "aws_iam_policy_document" "observability" {
  statement {
    sid    = "DescribeApplicationLogStreams"
    effect = "Allow"

    actions = [
      "logs:DescribeLogStreams"
    ]

    resources = [
      for arn in local.log_group_arns :
      "${arn}:*"
    ]
  }

  statement {
    sid    = "PublishApplicationLogs"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    resources = [
      for arn in local.log_group_arns :
      "${arn}:log-stream:*"
    ]
  }

  statement {
    sid    = "PublishApplicationMetrics"
    effect = "Allow"

    actions = [
      "cloudwatch:PutMetricData"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "cloudwatch:namespace"
      values   = [local.metric_namespace]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [local.region]
    }
  }
}

resource "aws_iam_role_policy" "observability" {
  name = "${local.name_prefix}-observability"

  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.observability.json
}
