include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "security_groups" {
  path = "${get_repo_root()}/terragrunt/_catalog/envcommon/security-groups.hcl"
}
