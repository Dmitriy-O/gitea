resource "aws_cloudwatch_metric_alarm" "agent_heartbeat" {
  count = var.enable_agent_heartbeat_alarm ? 1 : 0

  alarm_name = "${local.name_prefix}-agent-telemetry-missing"

  alarm_description = "CloudWatch Agent memory telemetry is missing across the application fleet."

  namespace   = "Gitea/${var.environment}"
  metric_name = "mem_used_percent"

  statistic = "SampleCount"

  comparison_operator = "LessThanThreshold"
  threshold           = 1

  period              = 300
  evaluation_periods  = 3
  datapoints_to_alarm = 3

  treat_missing_data = "breaching"

  alarm_actions = [
    aws_sns_topic.operations.arn
  ]

  ok_actions = [
    aws_sns_topic.operations.arn
  ]

  tags = local.tags
}
