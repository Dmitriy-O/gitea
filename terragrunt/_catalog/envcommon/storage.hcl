locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//storage"
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    availability_zones = [
      "us-east-1a",
      "us-east-1b",
    ]

    application_subnet_ids = [
      "subnet-0123456789abcdef0",
      "subnet-0123456789abcdef1",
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
    efs_security_group_id = "sg-0123456789abcdef0"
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

  application_subnets = zipmap(
    dependency.network.outputs.availability_zones,
    dependency.network.outputs.application_subnet_ids
  )

  efs_security_group_id = dependency.security_groups.outputs.efs_security_group_id

  git_uid = 1001
  git_gid = 1001

  force_destroy = local.env.environment == "dev" && get_env("GITEA_DISPOSABLE_DEV", "no") == "yes"
}
