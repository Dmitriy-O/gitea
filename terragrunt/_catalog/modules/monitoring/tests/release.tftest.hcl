mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }
}

variables {
  max_size                = 2
  connection_threshold    = 50
  efs_id                  = "fs-0123456789abcdef0"
  project_name            = "gitea"
  environment             = "dev"
  autoscaling_group_name  = "gitea-dev-asg"
  alb_arn_suffix          = "app/gitea-dev/0123456789abcdef"
  target_group_arn_suffix = "targetgroup/gitea-dev/0123456789abcdef"
  database_identifier     = "gitea-dev-postgres"
  cache_cluster_ids       = ["gitea-dev-valkey-001"]
  alert_email             = "operations@example.com"
}

run "alarm_delivery_contract" {
  command = plan

  assert {
    condition = (
      length(aws_cloudwatch_metric_alarm.this) > 0 &&
      alltrue([
        for alarm in aws_cloudwatch_metric_alarm.this :
        length(alarm.alarm_actions) > 0 && length(alarm.ok_actions) > 0
      ]) &&
      one(aws_sns_topic_subscription.email).protocol == "email"
    )
    error_message = "Every primary metric alarm needs incident and recovery actions."
  }
}
