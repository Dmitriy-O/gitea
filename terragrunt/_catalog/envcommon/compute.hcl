locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  account = read_terragrunt_config(
    find_in_parent_folders("account.hcl")
  ).locals

  is_prod = local.env.environment == "prod"

  bootstrap_template = "${get_repo_root()}/terragrunt/_catalog/modules/compute/templates/runtime.sh.tftpl"

  release_file = "${get_repo_root()}/releases/${local.env.environment}/current.json"

  release = fileexists(local.release_file) ? jsondecode(
    file(local.release_file)
  ) : null

  release_valid = try(
    local.release.environment == local.env.environment &&
    local.release.region == local.account.aws_region &&
    can(regex("^ami-[0-9a-f]{17}$", local.release.ami_id)) &&
    (
      local.is_prod
      ? local.release.status == "approved"
      : contains(
        ["candidate", "approved"],
        local.release.status
      )
    ),
    false
  )

  ami_id = (
    local.release_valid
    ? local.release.ami_id
    : (
      local.is_prod && local.ci_preview && !fileexists(local.release_file)
      ? "ami-00000000000000000"
      : ""
    )
  )

  domain = local.is_prod ? get_env(
    "GITEA_PROD_DOMAIN",
    ""
  ) : "gitea.test"
  ci_preview = (
    get_env("GITEA_CI_PREVIEW", "false") == "true" &&
    contains(
      ["init", "validate", "plan", "show"],
      get_terraform_command()
    )
  )

  preview_prod_alb = local.is_prod && local.ci_preview

  preview_target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:047472448571:targetgroup/gitea-prod-app/0123456789abcdef"
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//compute"

  before_hook "deployment_guard" {
    commands = ["apply"]

    execute = [
      "bash",
      "-c",
      "test '${local.env.environment}' = dev || { echo 'Production deployment is not enabled yet'; exit 1; }"
    ]
  }
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    application_subnet_ids = [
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
    application_security_group_id = "sg-0123456789abcdef0"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "instance_profile" {
  config_path = "../instance-profile"

  mock_outputs = {
    instance_profile_name = "gitea-${local.env.environment}-ec2"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "alb" {
  enabled     = !local.preview_prod_alb
  config_path = "../alb"

  mock_outputs = {
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:047472448571:targetgroup/gitea-${local.env.environment}-app/0123456789abcdef"
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "validate",
    "plan",
    "show",
  ]
}

dependency "app_config" {
  config_path = "../app-config"

  mock_outputs = {
    parameter_path = "/gitea/${local.env.environment}/app"

    database_secret_arn = "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/${local.env.environment}/app/database-mock-ABCDEF"

    application_secret_arn = "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/${local.env.environment}/app/application-mock-ABCDEF"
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
    auth_secret_arn = "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/${local.env.environment}/valkey/auth-mock-ABCDEF"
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

  ami_id = local.ami_id

  instance_type = local.is_prod ? "t3.small" : "t3.micro"

  application_subnet_ids = dependency.network.outputs.application_subnet_ids

  security_group_id = dependency.security_groups.outputs.application_security_group_id

  instance_profile_name = dependency.instance_profile.outputs.instance_profile_name

  target_group_arn = (
    local.preview_prod_alb
    ? local.preview_target_group_arn
    : dependency.alb.outputs.target_group_arn
  )

  min_size         = local.is_prod ? 2 : 1
  desired_capacity = local.is_prod ? 2 : 1
  max_size         = local.is_prod ? 4 : 2

  root_volume_size = 12

  cpu_target = 60

  health_check_grace_period = 300

  instance_warmup = 180

  user_data = templatefile(
    local.bootstrap_template,
    {
      cloudwatch_config = templatefile(
        "${get_repo_root()}/terragrunt/_catalog/modules/compute/templates/cloudwatch.json.tftpl",
        {
          environment = local.env.environment
        }
      )

      environment            = local.env.environment
      domain                 = local.domain
      auto_start             = "true"
      parameter_path         = dependency.app_config.outputs.parameter_path
      database_secret_arn    = dependency.app_config.outputs.database_secret_arn
      application_secret_arn = dependency.app_config.outputs.application_secret_arn
      cache_secret_arn       = dependency.cache.outputs.auth_secret_arn
    }
  )
}
