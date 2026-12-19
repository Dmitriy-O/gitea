locals {
  name_prefix = "${var.project_name}-${var.environment}"

  instance_tags = {
    Name        = "${local.name_prefix}-app"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = "DmytroOvs"
    Component   = "application"
  }
}
