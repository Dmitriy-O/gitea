locals {
  name_prefix = "${var.project_name}-${var.environment}"

  alb_name = "${local.name_prefix}-alb"

  target_group_name = "${local.name_prefix}-app"

  ssl_policy = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

locals {
  https_enabled = var.certificate_arn != null
}
