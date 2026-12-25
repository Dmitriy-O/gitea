locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//app-config"
}

dependency "database" {
  config_path = "../database"

  mock_outputs = {
    master_secret_arn = "arn:aws:secretsmanager:us-east-1:047472448571:secret:rds!db-mock-ABCDEF"
    database_address  = "postgres.mock.us-east-1.rds.amazonaws.com"
    database_port     = 5432
    database_name     = "gitea"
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

  mock_outputs_merge_strategy_with_state = (
    get_env("GITEA_CI_PREVIEW", "false") == "true" &&
    contains(
      ["init", "validate", "plan", "show"],
      get_terraform_command()
    )
    ? "shallow"
    : "no_merge"
  )

  mock_outputs = {
    primary_endpoint = "valkey.mock.cache.amazonaws.com"
    port             = 6379
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "storage" {
  config_path = "../storage"

  mock_outputs = {
    s3_bucket_name      = "gitea-mock-objects"
    efs_file_system_id  = "fs-0123456789abcdef0"
    efs_access_point_id = "fsap-0123456789abcdef0"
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

  master_secret_arn   = dependency.database.outputs.master_secret_arn
  application_subnets = dependency.network.outputs.application_subnet_ids
  application_sg      = dependency.sg.outputs.application_security_group_id
  database_address    = dependency.database.outputs.database_address
  database_port       = dependency.database.outputs.database_port
  database_name       = dependency.database.outputs.database_name
  database_username   = "gitea_app"

  cache_endpoint = dependency.cache.outputs.primary_endpoint
  cache_port     = dependency.cache.outputs.port

  s3_bucket_name = dependency.storage.outputs.s3_bucket_name

  efs_file_system_id  = dependency.storage.outputs.efs_file_system_id
  efs_access_point_id = dependency.storage.outputs.efs_access_point_id

  secret_version = 1
}

dependency "network" {
  config_path = "../network"
  mock_outputs = {
    application_subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "plan", "validate", "show"]
}

dependency "sg" {
  config_path = "../security-groups"
  mock_outputs = {
    application_security_group_id = "sg-0123456789abcdef0"
  }
  mock_outputs_allowed_terraform_commands = ["init", "plan", "validate", "show"]
}
