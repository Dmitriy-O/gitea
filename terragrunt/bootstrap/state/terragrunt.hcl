terraform_binary = "terraform"

locals {
  account = read_terragrunt_config(
    find_in_parent_folders("account.hcl")
  ).locals

  state_bucket_name = "gitea-${local.account.aws_account_id}-tfstate-${local.account.aws_region}"
}

terraform {
  source = "${get_terragrunt_dir()}/../../_catalog/modules//state-bucket"
}

generate "provider" {
  path      = "provider.generated.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<EOF_PROVIDER
provider "aws" {
  region              = "${local.account.aws_region}"
  allowed_account_ids = ["${local.account.aws_account_id}"]

  default_tags {
    tags = {
      Project     = "gitea"
      Environment = "bootstrap"
      Owner       = "DmytroOvs"
      ManagedBy   = "Terraform"
    }
  }
}
EOF_PROVIDER
}

generate "backend" {
  path      = "backend.generated.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<EOF_BACKEND
terraform {
  backend "local" {
    path = "${get_terragrunt_dir()}/terraform.tfstate"
  }
}
EOF_BACKEND
}

inputs = {
  bucket_name = local.state_bucket_name
}
