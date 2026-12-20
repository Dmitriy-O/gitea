resource "aws_cloudwatch_log_group" "application" {
  for_each = toset(local.log_group_names)

  name = each.value

  retention_in_days = var.environment == "prod" ? 30 : 7

  tags = {
    Name        = each.value
    Project     = var.project_name
    Environment = var.environment
    Component   = "logging"
    ManagedBy   = "Terraform"
  }
}
