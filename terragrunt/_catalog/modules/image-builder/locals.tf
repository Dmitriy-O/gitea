data "aws_region" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  builder_name = "${local.name_prefix}-packer-builder"

  builder_subnet_id = var.public_subnet_ids[0]

  region = data.aws_region.current.region
}
