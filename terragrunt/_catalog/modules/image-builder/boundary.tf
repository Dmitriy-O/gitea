resource "aws_iam_policy" "boundary" {
  count  = var.manage_dev_boundary ? 1 : 0
  name   = "GiteaImageBuilderBoundary"
  policy = data.aws_iam_policy_document.ssm.json
}
