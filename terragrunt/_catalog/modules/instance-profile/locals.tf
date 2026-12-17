data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_partition" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  role_name = "${local.name_prefix}-ec2"

  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region
  partition  = data.aws_partition.current.partition

  parameter_path = "/${var.project_name}/${var.environment}/app"

  parameter_arn = "arn:${local.partition}:ssm:${local.region}:${local.account_id}:parameter${local.parameter_path}/*"

  secret_arns = distinct(concat(
    [var.cache_secret_arn],
    var.application_secret_arns
  ))
}
