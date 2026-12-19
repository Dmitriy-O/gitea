include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "app_config" {
  path = "${get_repo_root()}/terragrunt/_catalog/envcommon/app-config.hcl"
}
