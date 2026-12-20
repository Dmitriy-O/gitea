locals {
  ci_preview = (
    get_env("GITEA_CI_PREVIEW", "false") == "true" &&
    contains(
      ["init", "validate", "plan", "show"],
      get_terraform_command()
    )
  )
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  cache_config = {
    dev = {
      node_type                = "cache.t4g.micro"
      replica_count            = 0
      snapshot_retention_limit = 0
    }

    prod = {
      node_type                = "cache.t4g.small"
      replica_count            = 1
      snapshot_retention_limit = 7
    }
  }

  config = local.cache_config[local.env.environment]
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//cache"
  before_hook "reject_preview_apply" {
    commands = ["apply"]

    execute = [
      "bash",
      "-c",
      "test \"$GITEA_CI_PREVIEW\" != true || { echo 'Preview cannot be applied'; exit 1; }"
    ]
  }
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    database_subnet_ids = [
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
    redis_security_group_id = "sg-0123456789abcdef0"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

inputs = {
  project_name   = "gitea"
  environment    = local.env.environment
  ci_preview     = local.ci_preview
  engine_version = "8.2"

  subnet_ids        = dependency.network.outputs.database_subnet_ids
  security_group_id = dependency.security_groups.outputs.redis_security_group_id

  node_type                = local.config.node_type
  replica_count            = local.config.replica_count
  snapshot_retention_limit = local.config.snapshot_retention_limit

  auth_token_version = 1
}
