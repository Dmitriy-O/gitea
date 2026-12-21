# Existing installations retain the administrator-owned boundary. For a fresh
# account build a ceiling with the exact bucket, filesystem and secret ARNs.
data "aws_iam_policy_document" "boundary" {
  count = var.environment == "dev" && var.manage_dev_boundary ? 1 : 0
  source_policy_documents = [
    data.aws_iam_policy_document.storage.json,
    data.aws_iam_policy_document.configuration.json,
    data.aws_iam_policy_document.ssm.json,
    data.aws_iam_policy_document.observability.json,
  ]
}

resource "aws_iam_policy" "boundary" {
  count  = var.environment == "dev" && var.manage_dev_boundary ? 1 : 0
  name   = "GiteaDevRuntimeBoundary"
  policy = data.aws_iam_policy_document.boundary[0].json
}
