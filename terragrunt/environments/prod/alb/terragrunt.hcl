include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "alb" {
  path = "${get_repo_root()}/terragrunt/_catalog/envcommon/alb.hcl"
}
