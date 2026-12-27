include "root" {
  path = find_in_parent_folders("root.hcl")
}

exclude {
  if      = get_env("GITEA_REVIEW_DEV_ACCESS", "no") != "yes"
  actions = ["all"]
}

inputs = {
  logs_json     = file("${get_repo_root()}/iam/operator/dev-logs-operator.json")
  db_json       = file("${get_repo_root()}/iam/operator/dev-db-init-operator.json")
  boundary_json = get_env("GITEA_DB_BOUNDARY_JSON", "")
}
