locals {
  env = read_terragrunt_config(
    find_in_parent_folders("env.hcl")
  ).locals
}

terraform {
  source = "${get_repo_root()}/terragrunt/_catalog/modules//network"
}

inputs = {
  project_name       = "gitea"
  environment        = local.env.environment
  vpc_cidr           = local.env.vpc_cidr
  availability_zones = local.env.availability_zones
  nat_mode           = local.env.nat_mode
}
