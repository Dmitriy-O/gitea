data "aws_iam_policy_document" "configuration" {
  statement {
    sid    = "ReadApplicationSecrets"
    effect = "Allow"

    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret"
    ]

    resources = local.secret_arns
  }

  statement {
    sid    = "ReadApplicationParameters"
    effect = "Allow"

    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:GetParametersByPath"
    ]

    resources = [
      trimsuffix(local.parameter_arn, "/*"),
      local.parameter_arn
    ]
  }
}

resource "aws_iam_role_policy" "configuration" {
  name = "${local.name_prefix}-configuration"

  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.configuration.json
}
