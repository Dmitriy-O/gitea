locals {
  name_prefix = "${var.project_name}-${var.environment}"

  cache_name = "${local.name_prefix}-valkey"

  port = 6379

  node_count = 1 + var.replica_count

  high_availability = var.replica_count > 0
}
