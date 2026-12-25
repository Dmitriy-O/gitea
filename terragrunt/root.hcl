terraform_binary = "terraform"

locals {
  account = read_terragrunt_config(
    find_in_parent_folders("account.hcl")
  ).locals

  state_bucket_name = "gitea-${local.account.aws_account_id}-tfstate-${local.account.aws_region}"

  environment = startswith(path_relative_to_include(), "bootstrap/") ? "bootstrap" : split("/", path_relative_to_include())[1]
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
      Environment = "${local.environment}"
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
  backend "s3" {
    bucket              = "${local.state_bucket_name}"
    key                 = "${path_relative_to_include()}/terraform.tfstate"
    region              = "${local.account.aws_region}"
    encrypt             = true
    use_lockfile        = true
    allowed_account_ids = ["${local.account.aws_account_id}"]
  }
}
EOF_BACKEND
}

terraform {
  before_hook "require_approved_environment" {
    commands = ["apply"]
    execute = [
      "bash", "-ec",
      "test \"$GITEA_CI_PREVIEW\" != true && { test '${local.environment}' != prod || test \"$GITEA_APPROVED_PROD\" = yes; }"
    ]
  }
}
