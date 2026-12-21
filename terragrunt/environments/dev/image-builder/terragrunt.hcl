include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals

  account = read_terragrunt_config(
    find_in_parent_folders("account.hcl")
  ).locals

  boundary_name = "GiteaImageBuilderBoundary"
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//image-builder"
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    vpc_id = "vpc-0123456789abcdef0"

    public_subnet_ids = [
      "subnet-0123456789abcdef0",
      "subnet-0123456789abcdef1"
    ]
  }

  mock_outputs_allowed_terraform_commands = [
    "init",
    "show",
    "validate",
    "plan",
  ]
}

inputs = {
  manage_dev_boundary = local.env.environment == "dev" && local.env.manage_dev_boundaries
  project_name        = "gitea"
  environment         = local.env.environment

  vpc_id            = dependency.network.outputs.vpc_id
  public_subnet_ids = dependency.network.outputs.public_subnet_ids

  permissions_boundary_arn = "arn:aws:iam::${local.account.aws_account_id}:policy/${local.boundary_name}"
}
