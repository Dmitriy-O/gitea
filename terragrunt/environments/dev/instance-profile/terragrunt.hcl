include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "instance_profile" {
  path = "${get_repo_root()}/terragrunt/_catalog/envcommon/instance-profile.hcl"
}
