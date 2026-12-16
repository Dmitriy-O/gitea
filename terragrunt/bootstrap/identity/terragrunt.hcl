include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "${get_terragrunt_dir()}/../../_catalog/modules//identity"
}

inputs = {
  project_name         = "gitea"
  github_owner         = "Dmitriy-O"
  github_repository    = "gitea"
  github_owner_id      = "104278212"
  github_repository_id = "1495544476"

  state_bucket_name = include.root.locals.state_bucket_name
}
