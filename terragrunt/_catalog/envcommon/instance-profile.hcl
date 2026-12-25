locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  account = read_terragrunt_config(
    find_in_parent_folders("account.hcl")
  ).locals

  region     = local.account.aws_region
  account_id = local.account.aws_account_id
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//instance-profile"
}

dependency "storage" {
  config_path = "../storage"

  mock_outputs = {
    s3_bucket_arn = "arn:aws:s3:::gitea-mock-objects"

    efs_file_system_arn = "arn:aws:elasticfilesystem:${local.region}:${local.account_id}:file-system/fs-0123456789abcdef0"

    efs_access_point_arn = "arn:aws:elasticfilesystem:${local.region}:${local.account_id}:access-point/fsap-0123456789abcdef0"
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
    auth_secret_arn = "arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:gitea/${local.env.environment}/valkey/auth-mock-ABCDEF"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

inputs = {
  manage_dev_boundary = local.env.environment == "dev" && local.env.manage_dev_boundaries
  project_name        = "gitea"
  environment         = local.env.environment

  s3_bucket_arn = dependency.storage.outputs.s3_bucket_arn

  efs_file_system_arn = dependency.storage.outputs.efs_file_system_arn

  efs_access_point_arn = dependency.storage.outputs.efs_access_point_arn

  cache_secret_arn = dependency.cache.outputs.auth_secret_arn

  application_secret_arns = dependency.app_config.outputs.application_secret_arns
}

dependency "app_config" {
  config_path = "../app-config"

  mock_outputs = {
    application_secret_arns = [
      "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/${local.env.environment}/app/database-mock-ABCDEF",
      "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/${local.env.environment}/app/security-mock-ABCDEF"
    ]
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}
