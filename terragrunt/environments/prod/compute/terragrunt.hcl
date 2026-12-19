include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "compute" {
  path = "${get_repo_root()}/terragrunt/_catalog/envcommon/compute.hcl"
}
