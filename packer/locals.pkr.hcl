locals {
  build_timestamp = formatdate("YYYYMMDDhhmmss", timestamp())

  ami_name = "${var.project_name}-${var.gitea_version}-${var.git_sha}-${local.build_timestamp}"

  common_tags = {
    Project      = var.project_name
    ManagedBy    = "Packer"
    GiteaVersion = var.gitea_version
    GitSHA       = var.git_sha
    Owner        = "DmytroOvs"
    Purpose      = "GoldenAMI"
    Bootstrap    = "ansible-v1"
  }
}
