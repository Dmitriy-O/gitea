mock_provider "aws" {}

variables {
  project_name     = "gitea"
  environment      = "dev"
  vpc_id           = "vpc-0123456789abcdef0"
  application_port = 3000
}

run "security_group_inventory" {
  command = plan

  assert {
    condition     = length(aws_security_group.this) == 5
    error_message = "Expected five tier-specific security groups."
  }

  assert {
    condition = (
      toset(keys(aws_security_group.this)) ==
      toset(["alb", "app", "database", "redis", "efs"])
    )

    error_message = "Unexpected security group inventory."
  }
}

run "public_ingress_restrictions" {
  command = plan

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.alb_public) == 2
    error_message = "ALB must expose only HTTP and HTTPS rules."
  }

  assert {
    condition = alltrue([
      for rule in aws_vpc_security_group_ingress_rule.alb_public :
      contains([80, 443], rule.from_port) &&
      rule.from_port == rule.to_port &&
      rule.ip_protocol == "tcp"
    ])

    error_message = "Unexpected public ingress port."
  }
}

run "application_network_access" {
  command = plan

  assert {
    condition = (
      aws_vpc_security_group_ingress_rule.internal["alb_to_app"].from_port == 3000
    )

    error_message = "ALB must connect to Gitea on TCP 3000."
  }

  assert {
    condition = (
      aws_vpc_security_group_ingress_rule.internal["app_to_database"].from_port == 5432
    )

    error_message = "PostgreSQL must use TCP 5432."
  }

  assert {
    condition = (
      aws_vpc_security_group_ingress_rule.internal["app_to_redis"].from_port == 6379
    )

    error_message = "Valkey must use TCP 6379."
  }

  assert {
    condition = (
      aws_vpc_security_group_ingress_rule.internal["app_to_efs"].from_port == 2049
    )

    error_message = "EFS must use TCP 2049."
  }
}

run "internal_rule_restrictions" {
  command = plan

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.internal) == 4
    error_message = "Unexpected internal ingress rule count."
  }

  assert {
    condition = alltrue([
      for rule in aws_vpc_security_group_ingress_rule.internal :
      rule.ip_protocol == "tcp" &&
      rule.from_port == rule.to_port
    ])

    error_message = "Internal rules must use individual TCP ports."
  }
}

run "application_https_egress" {
  command = plan

  assert {
    condition = (
      aws_vpc_security_group_egress_rule.app_https.ip_protocol == "tcp" &&
      aws_vpc_security_group_egress_rule.app_https.from_port == 443 &&
      aws_vpc_security_group_egress_rule.app_https.to_port == 443
    )

    error_message = "External application egress must use TCP 443."
  }
}

run "invalid_application_port" {
  command = plan

  variables {
    application_port = 70000
  }

  expect_failures = [
    var.application_port
  ]
}
