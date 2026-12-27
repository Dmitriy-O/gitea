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

resource "aws_iam_role" "this" {
  name = local.role_name

  description = "Runtime IAM role for Gitea EC2 instances."

  assume_role_policy = data.aws_iam_policy_document.trust.json

  permissions_boundary = var.environment == "dev" ? (
    var.manage_dev_boundary ? aws_iam_policy.boundary[0].arn : "arn:${local.partition}:iam::${local.account_id}:policy/GiteaDevRuntimeBoundary"
  ) : null

  tags = {
    Name = local.role_name
  }
}

resource "aws_iam_instance_profile" "this" {
  name = local.role_name
  role = aws_iam_role.this.name

  tags = {
    Name = local.role_name
  }
}
