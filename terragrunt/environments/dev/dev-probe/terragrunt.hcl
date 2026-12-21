exclude {
  if      = get_env("GITEA_DEV_PROBE", "no") != "yes"
  actions = ["all"]
}

include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  ac = "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/dev"
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//dev-probe"
  before_hook "explicit_lab_opt_in" {
    commands = ["apply"]
    execute  = ["bash", "-c", "test \"$GITEA_DEV_PROBE\" = yes || { echo 'Set GITEA_DEV_PROBE=yes for dev-probe only'; exit 1; }"]
  }
}

dependency "network" {
  config_path                             = "../network"
  mock_outputs                            = { application_subnet_ids = ["subnet-0123456789abcdef0"] }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "show"]
}

dependency "sg" {
  config_path                             = "../security-groups"
  mock_outputs                            = { application_security_group_id = "sg-0123456789abcdef0" }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "show"]
}

dependency "profile" {
  config_path = "../instance-profile"
  mock_outputs = {
    instance_profile_name = "gitea-dev-ec2"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "show"]
}

dependency "config" {
  config_path = "../app-config"
  mock_outputs = {
    metrics_secret_arn     = "${local.ac}/app/metrics-mock-ABCDEF"
    database_secret_arn    = "${local.ac}/app/database-mock-ABCDEF"
    application_secret_arn = "${local.ac}/app/security-mock-ABCDEF"
    parameter_path         = "/gitea/dev/app"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "show"]
}

dependency "cache" {
  config_path = "../cache"
  mock_outputs = {
    auth_secret_arn = "${local.ac}/valkey/auth-mock-ABCDEF"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "show"]
}

inputs = {
  subnet  = dependency.network.outputs.application_subnet_ids[0]
  profile = dependency.profile.outputs.instance_profile_name
  sg      = dependency.sg.outputs.application_security_group_id
  ami     = get_env("GITEA_AMI_ID", "")
  runtime = templatefile("${get_repo_root()}/terragrunt/_catalog/modules/compute/templates/runtime.sh.tftpl", {
    environment            = "dev"
    domain                 = "localhost"
    auto_start             = "false"
    parameter_path         = dependency.config.outputs.parameter_path
    metrics_secret_arn     = dependency.config.outputs.metrics_secret_arn
    database_secret_arn    = dependency.config.outputs.database_secret_arn
    application_secret_arn = dependency.config.outputs.application_secret_arn
    cache_secret_arn       = dependency.cache.outputs.auth_secret_arn
    cloudwatch_config = templatefile(
      "${get_repo_root()}/terragrunt/_catalog/modules/compute/templates/cloudwatch.json.tftpl",
      {
        environment = "dev"
      }
    )
  })
}
