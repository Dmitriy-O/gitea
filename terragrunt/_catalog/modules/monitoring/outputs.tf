output "dashboard_name" {
  description = "CloudWatch operations dashboard name."
  value       = aws_cloudwatch_dashboard.this.dashboard_name
}

output "dashboard_arn" {
  description = "CloudWatch dashboard ARN."
  value       = aws_cloudwatch_dashboard.this.dashboard_arn
}

output "sns_topic_arn" {
  description = "Operational notification topic ARN."
  value       = aws_sns_topic.operations.arn
}

output "alarm_names" {
  description = "All CloudWatch alarm names."

  value = merge(
    {
      for key, alarm in aws_cloudwatch_metric_alarm.this :
      key => alarm.alarm_name
    },
    {
      for key, alarm in aws_cloudwatch_metric_alarm.logs :
      key => alarm.alarm_name
    }
  )
}

output "alarm_arns" {
  description = "All CloudWatch alarm ARNs."

  value = merge(
    {
      for key, alarm in aws_cloudwatch_metric_alarm.this :
      key => alarm.arn
    },
    {
      for key, alarm in aws_cloudwatch_metric_alarm.logs :
      key => alarm.arn
    }
  )
}

output "alarm_count" {
  description = "Total number of operational alarms."

  value = (
    length(aws_cloudwatch_metric_alarm.this) +
    length(aws_cloudwatch_metric_alarm.logs) + length(aws_cloudwatch_metric_alarm.agent_heartbeat)
  )
}

output "log_metric_filters" {
  description = "CloudWatch log metric filters."

  value = {
    for key, filter in aws_cloudwatch_log_metric_filter.this :
    key => filter.name
  }
}

output "saved_queries" {
  description = "CloudWatch Logs Insights saved queries."

  value = {
    for key, query in aws_cloudwatch_query_definition.this :
    key => query.name
  }
}
