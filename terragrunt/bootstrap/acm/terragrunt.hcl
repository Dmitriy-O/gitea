include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_terragrunt_dir()}/../../_catalog/modules//acm"
}

inputs = {
  project_name = "gitea"

  domains = {
    dev  = get_env("GITEA_DEV_DOMAIN", "")
    prod = get_env("GITEA_PROD_DOMAIN", "")
  }
}
