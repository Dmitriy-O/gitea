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
  description = "CloudWatch alarm names."

  value = {
    for key, alarm in aws_cloudwatch_metric_alarm.this :
    key => alarm.alarm_name
  }
}

output "alarm_arns" {
  description = "CloudWatch alarm ARNs."

  value = {
    for key, alarm in aws_cloudwatch_metric_alarm.this :
    key => alarm.arn
  }
}

output "alarm_count" {
  description = "Number of configured CloudWatch alarms."
  value       = length(aws_cloudwatch_metric_alarm.this)
}
