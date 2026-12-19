locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  account = read_terragrunt_config(
    find_in_parent_folders("account.hcl")
  ).locals

  is_prod = local.env.environment == "prod"

  bootstrap_template = "${get_repo_root()}/terragrunt/_catalog/modules/compute/templates/user-data.sh.tftpl"

  ami_id = get_env(
    "GITEA_AMI_ID",
    "ami-07223b843b93ea3d9"
  )
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//compute"

  before_hook "prevent_incomplete_deployment" {
    commands = ["apply"]

    execute = [
      "bash",
      "-c",
      "echo 'Compute deployment blocked: runtime bootstrap is incomplete.' >&2; exit 1"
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
    "validate",
    "plan",
  ]
}

dependency "security_groups" {
  config_path = "../security-groups"

  mock_outputs = {
    application_security_group_id = "sg-0123456789abcdef0"
  }

  mock_outputs_allowed_terraform_commands = [
    "validate",
    "plan",
  ]
}

dependency "instance_profile" {
  config_path = "../instance-profile"

  mock_outputs = {
    instance_profile_name = "gitea-${local.env.environment}-ec2"
    parameter_path        = "/gitea/${local.env.environment}/app"
  }

  mock_outputs_allowed_terraform_commands = [
    "validate",
    "plan",
  ]
}

dependency "alb" {
  config_path = "../alb"

  mock_outputs = {
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:047472448571:targetgroup/gitea-${local.env.environment}-app/0123456789abcdef"
  }

  mock_outputs_allowed_terraform_commands = [
    "validate",
    "plan",
  ]
}

dependency "app_config" {
  config_path = "../app-config"

  mock_outputs = {
    parameter_path = "/gitea/${local.env.environment}/app"
  }

  mock_outputs_allowed_terraform_commands = [
    "validate",
    "plan",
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

  target_group_arn = dependency.alb.outputs.target_group_arn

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
      aws_region     = local.account.aws_region
      environment    = local.env.environment
      parameter_path = dependency.app_config.outputs.parameter_path
    }
  )
}
