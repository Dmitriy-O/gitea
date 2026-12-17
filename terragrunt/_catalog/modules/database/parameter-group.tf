resource "aws_db_parameter_group" "this" {
  name_prefix = "${local.name_prefix}-postgres-"
  family      = local.parameter_group_family

  description = "PostgreSQL parameter group for Gitea."

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${local.name_prefix}-postgres"
  }
}
