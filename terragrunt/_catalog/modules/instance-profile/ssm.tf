data "aws_iam_policy_document" "ssm" {
  statement {
    sid    = "RegisterManagedInstance"
    effect = "Allow"

    actions = [
      "ssm:UpdateInstanceInformation"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [local.region]
    }
  }

  statement {
    sid    = "SessionManagerCommunication"
    effect = "Allow"

    actions = [
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [local.region]
    }
  }
}

resource "aws_iam_role_policy" "ssm" {
  name = "${local.name_prefix}-ssm"

  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.ssm.json
}
