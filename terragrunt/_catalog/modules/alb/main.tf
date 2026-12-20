resource "aws_lb" "this" {
  name               = local.alb_name
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    var.security_group_id
  ]

  subnets = var.public_subnet_ids

  enable_deletion_protection = var.deletion_protection

  enable_http2 = true

  drop_invalid_header_fields = true

  idle_timeout = var.idle_timeout

  lifecycle {
    precondition {
      condition = (
        var.environment != "prod" ||
        var.deletion_protection
      )

      error_message = "Production ALB requires deletion protection."
    }

    precondition {
      condition = (
        var.environment != "prod" ||
        local.https_enabled
      )

      error_message = "Production ALB requires an ACM certificate."
    }
  }

  tags = {
    Name = local.alb_name
  }
}
