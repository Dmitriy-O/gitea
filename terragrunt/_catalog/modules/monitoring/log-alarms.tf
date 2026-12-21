locals {
  log_alarm_definitions = {
    bootstrap_failures = {
      description = "Gitea bootstrap failed on an application instance."
      threshold   = 1
    }

    application_panics = {
      description = "A Gitea panic or fatal error was detected."
      threshold   = 1
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "logs" {
  for_each = local.log_alarm_definitions

  alarm_name = "${local.name_prefix}-${replace(each.key, "_", "-")}"

  alarm_description = each.value.description

  namespace = "Gitea/${var.environment}"

  metric_name = local.log_metric_definitions[each.key].name

  statistic           = "Sum"
  comparison_operator = "GreaterThanOrEqualToThreshold"

  threshold           = each.value.threshold
  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1

  treat_missing_data = "notBreaching"

  alarm_actions = [
    aws_sns_topic.operations.arn
  ]

  ok_actions = [
    aws_sns_topic.operations.arn
  ]

  depends_on = [
    aws_cloudwatch_log_metric_filter.this
  ]

  tags = local.tags
}
