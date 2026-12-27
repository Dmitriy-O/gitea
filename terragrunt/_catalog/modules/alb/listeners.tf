resource "aws_lb_listener" "http" {
  count = local.https_enabled ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = {
    Name = "${local.name_prefix}-http-redirect"
  }
}

resource "aws_lb_listener" "https" {
  count = local.https_enabled ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port            = 443
  protocol        = "HTTPS"
  ssl_policy      = local.ssl_policy
  certificate_arn = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.application.arn
  }

  tags = {
    Name = "${local.name_prefix}-https"
  }
}

resource "aws_lb_listener_rule" "deny_metrics" {
  count = local.https_enabled ? 1 : 0

  listener_arn = aws_lb_listener.https[0].arn

  priority = 10

  action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "Not Found"
      status_code  = "404"
    }
  }

  condition {
    path_pattern {
      values = [
        "/metrics",
        "/metrics/*"
      ]
    }
  }

  tags = {
    Name = "${local.name_prefix}-deny-public-metrics"
  }
}
