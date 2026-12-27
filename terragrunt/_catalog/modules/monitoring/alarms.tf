locals {
  metrics = merge(
    local.compute_metrics,
    local.capacity_metrics,
    local.host_metrics,
    local.alb_metrics,
    local.database_metrics,
    local.cache_memory_metrics,
    local.cache_eviction_metrics
  )
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = local.metrics

  alarm_name = "${local.name_prefix}-${replace(each.key, "_", "-")}"

  alarm_description = each.value.description

  namespace   = each.value.namespace
  metric_name = each.value.metric
  dimensions  = each.value.dimensions

  statistic           = each.key == "alb_latency" ? null : each.value.statistic
  extended_statistic  = each.key == "alb_latency" ? "p95" : null
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold

  period              = each.value.period
  evaluation_periods  = each.value.evaluations
  datapoints_to_alarm = each.value.datapoints

  treat_missing_data = each.value.missing

  actions_enabled = true

  alarm_actions = [
    aws_sns_topic.operations.arn
  ]

  ok_actions = [
    aws_sns_topic.operations.arn
  ]

  insufficient_data_actions = []

  tags = local.tags
}
