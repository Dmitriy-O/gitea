resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type = local.https_enabled ? "redirect" : "fixed-response"

    dynamic "redirect" {
      for_each = local.https_enabled ? [1] : []

      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }

    dynamic "fixed_response" {
      for_each = local.https_enabled ? [] : [1]

      content {
        content_type = "text/plain"
        message_body = "HTTPS required"
        status_code  = "403"
      }
    }
  }

  lifecycle {
    precondition {
      condition = (
        var.environment == "dev" ||
        local.https_enabled
      )

      error_message = "Production requires HTTPS."
    }
  }

  tags = {
    Name = "${local.name_prefix}-http"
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

resource "aws_lb_listener_rule" "dev_health" {
  count = (
    var.environment == "dev" &&
    !local.https_enabled
  ) ? 1 : 0

  listener_arn = aws_lb_listener.http.arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.application.arn
  }

  condition {
    path_pattern {
      values = ["/api/healthz"]
    }
  }

  condition {
    http_request_method {
      values = ["GET"]
    }
  }

  condition {
    source_ip {
      values = [var.dev_client_cidr]
    }
  }

  tags = {
    Name = "${local.name_prefix}-dev-health"
  }
}
