include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "network" {
  path = "${get_repo_root()}/terragrunt/_catalog/envcommon/network.hcl"
}
