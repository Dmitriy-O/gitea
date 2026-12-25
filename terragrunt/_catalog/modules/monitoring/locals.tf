data "aws_region" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  region = data.aws_region.current.region

  asg_dimensions = {
    AutoScalingGroupName = var.autoscaling_group_name
  }

  alb_dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.target_group_arn_suffix
  }

  database_dimensions = {
    DBInstanceIdentifier = var.database_identifier
  }

  tags = {
    Project     = var.project_name
    Environment = var.environment
    Component   = "monitoring"
    ManagedBy   = "Terraform"
  }
}
