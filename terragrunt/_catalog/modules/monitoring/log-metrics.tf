locals {
  log_metric_definitions = {
    bootstrap_failures = {
      name    = "BootstrapFailures"
      group   = "bootstrap"
      pattern = "\"BOOTSTRAP_FAILED\""
    }

    bootstrap_successes = {
      name    = "BootstrapSuccesses"
      group   = "bootstrap"
      pattern = "\"GITEA_READY\""
    }

    application_panics = {
      name    = "ApplicationPanics"
      group   = "application"
      pattern = "?\"panic:\" ?\"PANIC\" ?\"FATAL\""
    }
  }
}

resource "aws_cloudwatch_log_metric_filter" "this" {
  for_each = local.log_metric_definitions

  name = "${local.name_prefix}-${replace(each.key, "_", "-")}"

  log_group_name = "/${var.project_name}/${var.environment}/${each.value.group}"

  pattern = each.value.pattern

  metric_transformation {
    name      = each.value.name
    namespace = "Gitea/${var.environment}"
    value     = "1"
  }
}
