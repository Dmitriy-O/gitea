resource "aws_elasticache_replication_group" "this" {
  replication_group_id = local.cache_name
  description          = "Valkey replication group for Gitea."

  engine         = "valkey"
  engine_version = var.engine_version
  node_type      = var.node_type

  port = local.port

  num_cache_clusters = local.node_count

  automatic_failover_enabled = local.high_availability
  multi_az_enabled           = local.high_availability

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = [var.security_group_id]

  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  transit_encryption_mode    = "required"

  auth_token_wo = (
    var.ci_preview
    ? ephemeral.random_password.auth.result
    : ephemeral.aws_secretsmanager_secret_version.auth[0].secret_string
  )

  auth_token_wo_version = var.auth_token_version

  auth_token_update_strategy = "SET"

  snapshot_retention_limit = var.snapshot_retention_limit
  snapshot_window          = "03:00-04:00"

  maintenance_window = "sun:05:00-sun:06:00"

  auto_minor_version_upgrade = true
  apply_immediately          = false

  lifecycle {
    precondition {
      condition = (
        var.environment != "prod" ||
        (
          var.replica_count >= 1 &&
          var.snapshot_retention_limit >= 1
        )
      )

      error_message = "Production requires a replica and automatic snapshots."
    }
  }

  tags = {
    Name = local.cache_name
  }
}
