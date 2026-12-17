resource "aws_db_instance" "this" {
  identifier = "${local.name_prefix}-postgres"

  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  db_name  = local.database_name
  username = local.admin_username
  port     = 5432

  manage_master_user_password = true

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]

  parameter_group_name = aws_db_parameter_group.this.name

  publicly_accessible = false
  multi_az            = var.multi_az

  backup_retention_period = var.backup_retention_period
  backup_window           = "02:00-03:00"
  maintenance_window      = "sun:04:00-sun:05:00"

  auto_minor_version_upgrade  = true
  allow_major_version_upgrade = false

  deletion_protection = var.deletion_protection

  skip_final_snapshot = var.skip_final_snapshot

  final_snapshot_identifier = (
    var.skip_final_snapshot
    ? null
    : "${local.name_prefix}-postgres-final"
  )

  copy_tags_to_snapshot = true

  apply_immediately = false

  lifecycle {
    precondition {
      condition = (
        var.environment != "prod" ||
        (
          var.multi_az &&
          var.deletion_protection &&
          !var.skip_final_snapshot &&
          var.backup_retention_period >= 7
        )
      )

      error_message = "Production requires Multi-AZ, deletion protection, final snapshots and at least seven days of backups."
    }
  }

  tags = {
    Name = "${local.name_prefix}-postgres"
  }
}
