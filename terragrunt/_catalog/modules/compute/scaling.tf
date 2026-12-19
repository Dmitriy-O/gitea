resource "aws_autoscaling_policy" "cpu" {
  name = "${local.name_prefix}-cpu-target-tracking"

  autoscaling_group_name = aws_autoscaling_group.this.name

  policy_type = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = var.cpu_target

    disable_scale_in = false
  }
}
