locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  preview     = contains(["init", "plan", "validate", "show"], get_terraform_command())
  alert_email = get_env("GITEA_ALERT_EMAIL", "")
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//monitoring"
}

dependency "compute" {
  config_path                            = "../compute"
  mock_outputs_merge_strategy_with_state = local.preview ? "shallow" : "no_merge"

  mock_outputs = {
    autoscaling_group_name = "gitea-mock-asg"
    max_size               = 2
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "alb" {
  config_path = "../alb"

  mock_outputs = {
    alb_arn_suffix          = "app/gitea-mock/0123456789abcdef"
    target_group_arn_suffix = "targetgroup/gitea-mock/0123456789abcdef"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "database" {
  config_path = "../database"

  mock_outputs = {
    database_identifier = "gitea-mock-postgres"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "cache" {
  config_path = "../cache"

  mock_outputs = {
    cache_cluster_ids = [
      "gitea-mock-valkey-001"
    ]
  }

  mock_outputs_merge_strategy_with_state = local.preview ? "shallow" : "no_merge"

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

  efs_id                       = dependency.storage.outputs.efs_file_system_id
  max_size                     = dependency.compute.outputs.max_size
  connection_threshold         = local.env.environment == "prod" ? 120 : 50
  enable_agent_heartbeat_alarm = true

  autoscaling_group_name = dependency.compute.outputs.autoscaling_group_name

  alb_arn_suffix = dependency.alb.outputs.alb_arn_suffix

  target_group_arn_suffix = dependency.alb.outputs.target_group_arn_suffix

  database_identifier = dependency.database.outputs.database_identifier

  cache_cluster_ids = dependency.cache.outputs.cache_cluster_ids

  preview     = contains(["init", "plan", "validate", "show"], get_terraform_command())
  alert_email = local.alert_email != "" ? local.alert_email : null
}

dependency "storage" {
  config_path = "../storage"
  mock_outputs = {
    efs_file_system_id = "fs-0123456789abcdef0"
  }
  mock_outputs_allowed_terraform_commands = ["init", "plan", "validate", "show"]
}
