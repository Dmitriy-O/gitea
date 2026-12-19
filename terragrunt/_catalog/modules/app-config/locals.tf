locals {
  name_prefix = "${var.project_name}-${var.environment}"

  parameter_path = "/${var.project_name}/${var.environment}/app"

  secret_prefix = "${var.project_name}/${var.environment}/app"

  parameters = {
    database_host     = var.database_address
    database_port     = tostring(var.database_port)
    database_name     = var.database_name
    database_username = var.database_username

    cache_host = var.cache_endpoint
    cache_port = tostring(var.cache_port)

    s3_bucket = var.s3_bucket_name

    efs_file_system_id  = var.efs_file_system_id
    efs_access_point_id = var.efs_access_point_id

    application_port = "3000"
    environment      = var.environment
  }

  recovery_window = var.environment == "prod" ? 30 : 7
}
