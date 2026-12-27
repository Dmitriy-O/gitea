locals {
  database_metrics = {
    rds_cpu_high = {
      title       = "PostgreSQL CPU utilization"
      description = "PostgreSQL CPU utilization is high."
      namespace   = "AWS/RDS"
      metric      = "CPUUtilization"
      statistic   = "Average"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = var.cpu_threshold
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = local.database_dimensions
      missing     = "missing"
    }

    rds_storage_low = {
      title       = "PostgreSQL free storage"
      description = "PostgreSQL is running low on free disk space."
      namespace   = "AWS/RDS"
      metric      = "FreeStorageSpace"
      statistic   = "Minimum"
      comparison  = "LessThanThreshold"
      threshold   = var.database_free_storage_gib * 1024 * 1024 * 1024
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = local.database_dimensions
      missing     = "missing"
    }

    rds_memory_low = {
      title       = "PostgreSQL available memory"
      description = "PostgreSQL available memory is low."
      namespace   = "AWS/RDS"
      metric      = "FreeableMemory"
      statistic   = "Minimum"
      comparison  = "LessThanThreshold"
      threshold   = var.database_free_memory_mib * 1024 * 1024
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = local.database_dimensions
      missing     = "missing"
    }
  }
}
