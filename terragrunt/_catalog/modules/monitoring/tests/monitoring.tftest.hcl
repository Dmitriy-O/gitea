mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }
}

variables {
  max_size               = 2
  connection_threshold   = 50
  efs_id                 = "fs-0123456789abcdef0"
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
    condition     = length(aws_cloudwatch_metric_alarm.this) == 16
    error_message = "Expected sixteen monitoring alarms."
  }
}

run "dashboard_inventory" {
  command = plan

  assert {
    condition     = length(local.dashboard_widgets) == 16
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
    condition     = length(aws_cloudwatch_metric_alarm.this) == 18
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

run "host_memory_monitoring" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["ec2_memory_high"].threshold == 85 &&
      aws_cloudwatch_metric_alarm.this["ec2_memory_high"].metric_name == "mem_used_percent"
    )

    error_message = "Host memory monitoring configuration is invalid."
  }
}

run "host_disk_monitoring" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["ec2_disk_high"].threshold == 80 &&
      aws_cloudwatch_metric_alarm.this["ec2_disk_high"].metric_name == "disk_used_percent"
    )

    error_message = "Host disk monitoring configuration is invalid."
  }
}

run "log_filter_inventory" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_log_metric_filter.this) == 3
    error_message = "Expected three CloudWatch log metric filters."
  }
}

run "log_alarm_inventory" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.logs) == 2
    error_message = "Expected two log-based alarms."
  }
}

run "bootstrap_failure_detection" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.logs["bootstrap_failures"].threshold == 1 &&
      aws_cloudwatch_metric_alarm.logs["bootstrap_failures"].statistic == "Sum"
    )

    error_message = "Bootstrap failures must trigger operational alerts."
  }
}

run "saved_queries_inventory" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_query_definition.this) == 8
    error_message = "Expected eight saved Logs Insights queries."
  }
}

run "total_dev_alarm_count" {
  command = plan

  assert {
    condition     = output.alarm_count == 19
    error_message = "DEV must have nineteen operational alarms."
  }
}

run "production_metric_isolation" {
  command = plan

  variables {
    environment = "prod"
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["ec2_memory_high"].namespace == "Gitea/prod" &&
      aws_cloudwatch_metric_alarm.logs["bootstrap_failures"].namespace == "Gitea/prod"
    )

    error_message = "Production telemetry must use its own namespace."
  }
}

run "log_group_environment_isolation" {
  command = plan

  variables {
    environment = "prod"
  }

  assert {
    condition = alltrue([
      for filter in aws_cloudwatch_log_metric_filter.this :
      startswith(filter.log_group_name, "/gitea/prod/")
    ])

    error_message = "Production log filters must not read development logs."
  }
}

run "log_alarm_missing_data" {
  command = plan

  assert {
    condition = alltrue([
      for alarm in aws_cloudwatch_metric_alarm.logs :
      alarm.treat_missing_data == "notBreaching"
    ])

    error_message = "Missing error events must not trigger log alarms."
  }
}

run "heartbeat_disabled_by_default" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.agent_heartbeat) == 0
    error_message = "Heartbeat must be disabled for inactive environments."
  }
}

run "heartbeat_enabled" {
  command = plan

  variables {
    enable_agent_heartbeat_alarm = true
  }

  assert {
    condition = (
      length(aws_cloudwatch_metric_alarm.agent_heartbeat) == 1 &&
      aws_cloudwatch_metric_alarm.agent_heartbeat[0].treat_missing_data == "breaching" &&
      aws_cloudwatch_metric_alarm.agent_heartbeat[0].statistic == "SampleCount" &&
      output.alarm_count == 20
    )

    error_message = "Missing telemetry detection is incorrectly configured."
  }
}

run "required_slos" {
  command = plan
  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["alb_latency"].extended_statistic == "p95" &&
      aws_cloudwatch_metric_alarm.this["asg_at_capacity"].threshold == var.max_size &&
      aws_cloudwatch_metric_alarm.this["rds_connections"].threshold == var.connection_threshold &&
      aws_cloudwatch_metric_alarm.this["refresh_failed"].namespace == "AWS/Events" &&
      length(aws_cloudwatch_metric_alarm.error_rate.metric_query) == 4 &&
      length(local.overview_widgets) == 4
    )
    error_message = "Required alarms and service dashboard sections must remain available."
  }
}
