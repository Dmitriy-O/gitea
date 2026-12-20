locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  ci_preview = (
    get_env("GITEA_CI_PREVIEW", "false") == "true" &&
    contains(
      ["init", "validate", "plan", "show"],
      get_terraform_command()
    )
  )

  preview_certificate_arn = "arn:aws:acm:us-east-1:047472448571:certificate/00000000-0000-0000-0000-000000000002"
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//alb"
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    vpc_id = "vpc-0123456789abcdef0"

    public_subnet_ids = [
      "subnet-0123456789abcdef0",
      "subnet-0123456789abcdef1"
    ]
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "security_groups" {
  config_path = "../security-groups"

  mock_outputs = {
    alb_security_group_id = "sg-0123456789abcdef0"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "acm" {
  enabled     = local.env.environment == "prod" && !local.ci_preview
  config_path = "../../../bootstrap/acm"

  mock_outputs = {
    certificate_arns = {
      dev  = "arn:aws:acm:us-east-1:047472448571:certificate/00000000-0000-0000-0000-000000000001"
      prod = "arn:aws:acm:us-east-1:047472448571:certificate/00000000-0000-0000-0000-000000000002"
    }
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

inputs = {
  project_name = "gitea"
  environment  = local.env.environment

  vpc_id            = dependency.network.outputs.vpc_id
  public_subnet_ids = dependency.network.outputs.public_subnet_ids

  security_group_id = dependency.security_groups.outputs.alb_security_group_id

  certificate_arn = local.env.environment == "prod" ? (
    local.ci_preview
    ? local.preview_certificate_arn
    : dependency.acm.outputs.certificate_arns[local.env.environment]
  ) : null


  application_port  = 3000
  health_check_path = "/api/healthz"

  deletion_protection = local.env.environment == "prod"
  idle_timeout        = 120
}
