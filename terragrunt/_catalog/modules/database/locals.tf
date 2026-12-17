locals {
  name_prefix = "${var.project_name}-${var.environment}"

  database_name  = "gitea"
  admin_username = "gitea_admin"

  engine_major_version = split(".", var.engine_version)[0]

  parameter_group_family = "postgres${local.engine_major_version}"
}
