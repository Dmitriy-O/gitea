data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "AllowEC2AssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "builder" {
  name = local.builder_name

  description = "Minimal runtime role for temporary Packer EC2 builders."

  assume_role_policy   = data.aws_iam_policy_document.trust.json
  permissions_boundary = var.manage_dev_boundary ? aws_iam_policy.boundary[0].arn : var.permissions_boundary_arn

  tags = {
    Name    = local.builder_name
    Purpose = "ImageBuilder"
  }
}

resource "aws_iam_instance_profile" "builder" {
  name = local.builder_name
  role = aws_iam_role.builder.name

  tags = {
    Name    = local.builder_name
    Purpose = "ImageBuilder"
  }
}

data "aws_iam_policy_document" "ssm" {
  statement {
    sid    = "AllowSessionManagerConnectivity"
    effect = "Allow"

    actions = [
      "ssm:UpdateInstanceInformation",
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
  name = "${local.builder_name}-ssm"

  role   = aws_iam_role.builder.id
  policy = data.aws_iam_policy_document.ssm.json
}
