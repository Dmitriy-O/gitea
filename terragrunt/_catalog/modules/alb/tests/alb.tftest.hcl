mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "047472448571" }
  }
}

variables {
  project_name = "gitea"
  environment  = "dev"

  vpc_id = "vpc-0123456789abcdef0"

  public_subnet_ids = [
    "subnet-0123456789abcdef0",
    "subnet-0123456789abcdef1"
  ]

  security_group_id = "sg-0123456789abcdef0"

  application_port  = 3000
  health_check_path = "/api/healthz"

  deletion_protection = false
  idle_timeout        = 120
}

run "dev_without_certificate" {
  command = plan

  assert {
    condition     = length(aws_lb_listener.http) == 0
    error_message = "HTTP listener must not exist without a certificate."
  }

  assert {
    condition     = length(aws_lb_listener.https) == 0
    error_message = "HTTPS listener must not exist without a certificate."
  }
}

run "https_configuration" {
  command = plan

  variables {
    certificate_arn = "arn:aws:acm:us-east-1:047472448571:certificate/00000000-0000-0000-0000-000000000001"
  }

  assert {
    condition     = aws_lb_listener.https[0].port == 443
    error_message = "HTTPS listener must use port 443."
  }

  assert {
    condition     = aws_lb_listener.https[0].protocol == "HTTPS"
    error_message = "HTTPS listener must use TLS."
  }

  assert {
    condition     = aws_lb_listener.http[0].port == 80
    error_message = "Redirect listener must use port 80."
  }

  assert {
    condition     = aws_lb_listener.http[0].default_action[0].type == "redirect"
    error_message = "HTTP must only redirect to HTTPS."
  }

  assert {
    condition     = aws_lb_listener.http[0].default_action[0].redirect[0].protocol == "HTTPS"
    error_message = "HTTP redirect destination must use HTTPS."
  }

  assert {
    condition     = length(aws_lb_listener_rule.deny_metrics) == 1
    error_message = "Public access to metrics must be blocked."
  }

  assert {
    condition     = aws_lb_listener_rule.deny_metrics[0].action[0].type == "fixed-response"
    error_message = "Metrics must not be forwarded to Gitea."
  }
}

run "target_group_health_check" {
  command = plan

  assert {
    condition     = aws_lb_target_group.application.port == 3000
    error_message = "Gitea target group must use port 3000."
  }

  assert {
    condition     = aws_lb_target_group.application.health_check[0].enabled
    error_message = "Health checks must be enabled."
  }

  assert {
    condition     = aws_lb_target_group.application.health_check[0].path == "/api/healthz"
    error_message = "Gitea health endpoint is incorrect."
  }

  assert {
    condition     = aws_lb_target_group.application.health_check[0].matcher == "200"
    error_message = "Health checks must require HTTP 200."
  }
}

run "production_requires_certificate" {
  command = plan

  variables {
    environment         = "prod"
    deletion_protection = true
    certificate_arn     = null
  }

  expect_failures = [
    aws_lb.this
  ]
}

run "production_requires_deletion_protection" {
  command = plan

  variables {
    environment         = "prod"
    deletion_protection = false

    certificate_arn = "arn:aws:acm:us-east-1:047472448571:certificate/00000000-0000-0000-0000-000000000001"
  }

  expect_failures = [
    aws_lb.this
  ]
}

run "production_valid_configuration" {
  command = plan

  variables {
    environment         = "prod"
    deletion_protection = true

    certificate_arn = "arn:aws:acm:us-east-1:047472448571:certificate/00000000-0000-0000-0000-000000000001"
  }

  assert {
    condition     = aws_lb.this.enable_deletion_protection
    error_message = "Production deletion protection must be enabled."
  }

  assert {
    condition     = aws_lb.this.drop_invalid_header_fields
    error_message = "ALB must drop invalid HTTP headers."
  }
}
