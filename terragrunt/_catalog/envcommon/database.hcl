locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  database_config = {
    dev = {
      instance_class          = "db.t4g.micro"
      allocated_storage       = 20
      multi_az                = false
      backup_retention_period = 1
      deletion_protection     = false
      skip_final_snapshot     = true
    }

    prod = {
      instance_class          = "db.t4g.small"
      allocated_storage       = 50
      multi_az                = true
      backup_retention_period = 7
      deletion_protection     = true
      skip_final_snapshot     = false
    }
  }

  config = local.database_config[local.env.environment]
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//database"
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
    database_security_group_id = "sg-0123456789abcdef0"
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

  engine_version = "17.12"

  subnet_ids        = dependency.network.outputs.database_subnet_ids
  security_group_id = dependency.security_groups.outputs.database_security_group_id

  instance_class          = local.config.instance_class
  allocated_storage       = local.config.allocated_storage
  multi_az                = local.config.multi_az
  backup_retention_period = local.config.backup_retention_period
  deletion_protection     = local.config.deletion_protection
  skip_final_snapshot     = local.config.skip_final_snapshot
}
