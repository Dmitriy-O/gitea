include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_terragrunt_dir()}/../../_catalog/modules//budget"
}

inputs = {
  budget_name  = "gitea-monthly-budget"
  limit_amount = 10

  thresholds = [
    50,
    80,
    100
  ]
}
