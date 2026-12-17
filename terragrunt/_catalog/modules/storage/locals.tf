data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  bucket_name = join("-", [
    var.project_name,
    var.environment,
    "objects",
    data.aws_caller_identity.current.account_id,
    data.aws_region.current.region
  ])
}
