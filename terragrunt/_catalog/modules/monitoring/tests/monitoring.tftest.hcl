mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }
}

variables {
  project_name           = "gitea"
  environment            = "dev"
  autoscaling_group_name = "gitea-dev-asg"

  alb_arn_suffix          = "app/gitea-dev/0123456789abcdef"
  target_group_arn_suffix = "targetgroup/gitea-dev/0123456789abcdef"

  database_identifier = "gitea-dev-postgres"

  cache_cluster_ids = [
    "gitea-dev-valkey-001"
  ]
}

run "alarm_inventory" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.this) == 11
    error_message = "Expected eleven monitoring alarms."
  }
}

run "dashboard_inventory" {
  command = plan

  assert {
    condition     = length(local.dashboard_widgets) == 11
    error_message = "Every monitored metric must have a dashboard widget."
  }
}

run "cpu_configuration" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["ec2_cpu_high"].threshold == 80 &&
      aws_cloudwatch_metric_alarm.this["ec2_cpu_high"].period == 300 &&
      aws_cloudwatch_metric_alarm.this["ec2_cpu_high"].datapoints_to_alarm == 2
    )

    error_message = "Unexpected EC2 CPU threshold configuration."
  }
}

run "database_storage_threshold" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["rds_storage_low"].threshold ==
      5368709120
    )

    error_message = "Database free storage threshold must equal 5 GiB."
  }
}

run "application_availability" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["alb_no_healthy_targets"].treat_missing_data == "breaching" &&
      aws_cloudwatch_metric_alarm.this["alb_no_healthy_targets"].threshold == 1
    )

    error_message = "Application availability alarm must detect missing healthy targets."
  }
}

run "notifications_disabled_without_email" {
  command = plan

  assert {
    condition     = length(aws_sns_topic_subscription.email) == 0
    error_message = "Email subscription must be optional."
  }
}

run "notifications_enabled" {
  command = plan

  variables {
    alert_email = "operations@example.com"
  }

  assert {
    condition     = length(aws_sns_topic_subscription.email) == 1
    error_message = "One email subscription must be configured."
  }
}

run "multiple_cache_nodes" {
  command = plan

  variables {
    environment = "prod"

    cache_cluster_ids = [
      "gitea-prod-valkey-001",
      "gitea-prod-valkey-002"
    ]
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.this) == 13
    error_message = "Each additional cache node requires two additional alarms."
  }
}

run "invalid_cpu_threshold" {
  command = plan

  variables {
    cpu_threshold = 150
  }

  expect_failures = [
    var.cpu_threshold
  ]
}

run "invalid_environment" {
  command = plan

  variables {
    environment = "testing"
  }

  expect_failures = [
    var.environment
  ]
}
