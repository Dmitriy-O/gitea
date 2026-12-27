locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//security-groups"
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    vpc_id = "vpc-0123456789abcdef0"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

inputs = {
  project_name     = "gitea"
  environment      = local.env.environment
  vpc_id           = dependency.network.outputs.vpc_id
  application_port = 3000
}
