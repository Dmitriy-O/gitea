resource "aws_cloudwatch_event_rule" "refresh" {
  name = "${local.name_prefix}-refresh-failed"
  event_pattern = jsonencode({
    source        = ["aws.autoscaling"]
    "detail-type" = ["EC2 Auto Scaling Instance Refresh Failed", "EC2 Auto Scaling Instance Refresh Rollback Failed"]
    detail        = { AutoScalingGroupName = [var.autoscaling_group_name] }
  })
}

locals {
  capacity_metrics = {
    refresh_failed = {
      title       = "Failed instance refreshes"
      description = "ASG failed a rollout or rollback. Check instance refresh history."
      namespace   = "AWS/Events"
      metric      = "TriggeredRules"
      dimensions  = { RuleName = aws_cloudwatch_event_rule.refresh.name }
      statistic   = "Sum"
      threshold   = 1
      comparison  = "GreaterThanOrEqualToThreshold"
      period      = 60
      evaluations = 1
      datapoints  = 1
      missing     = "notBreaching"
    }
    asg_at_capacity = {
      title       = "ASG desired capacity"
      description = "Desired capacity at configured maximum for five minutes."
      namespace   = "AWS/AutoScaling"
      metric      = "GroupDesiredCapacity"
      dimensions  = local.asg_dimensions
      statistic   = "Minimum"
      threshold   = var.max_size
      comparison  = "GreaterThanOrEqualToThreshold"
      period      = 60
      evaluations = 5
      datapoints  = 5
      missing     = "missing"
    }
    rds_connections = {
      title       = "PostgreSQL connections"
      description = "Review Gitea connection pools and long-running transactions."
      namespace   = "AWS/RDS"
      metric      = "DatabaseConnections"
      dimensions  = local.database_dimensions
      statistic   = "Maximum"
      threshold   = var.connection_threshold
      comparison  = "GreaterThanOrEqualToThreshold"
      period      = 300
      evaluations = 3
      datapoints  = 2
      missing     = "missing"
    }
  }
}

resource "aws_cloudwatch_log_group" "refresh" {
  name              = "/aws/events/${local.name_prefix}-refresh"
  retention_in_days = var.environment == "prod" ? 30 : 7
}

resource "aws_cloudwatch_log_resource_policy" "refresh" {
  policy_name = "${local.name_prefix}-refresh"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = ["events.amazonaws.com", "delivery.logs.amazonaws.com"] }
      Action    = ["logs:CreateLogStream", "logs:PutLogEvents"]
      Resource  = "${aws_cloudwatch_log_group.refresh.arn}:*"
    }]
  })
}

resource "aws_cloudwatch_event_target" "refresh" {
  rule       = aws_cloudwatch_event_rule.refresh.name
  arn        = aws_cloudwatch_log_group.refresh.arn
  depends_on = [aws_cloudwatch_log_resource_policy.refresh]
}
