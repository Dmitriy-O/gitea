locals {
  log_queries = {
    slowest_requests = {
      group = "access"
      query = "fields time, path, status, target_ms | filter target_ms >= 0 | sort target_ms desc | limit 50"
    }
    top_clients_and_paths = {
      group = "access"
      query = "filter ispresent(client) | stats count(*) as requests by client, path | sort requests desc | limit 50"
    }
    bootstrap_failures = {
      group = "bootstrap"

      query = <<-QUERY
        fields @timestamp, @logStream, @message
        | filter @message like /BOOTSTRAP_FAILED|CLOUDWATCH_AGENT_FAILED/
        | sort @timestamp desc
        | limit 100
      QUERY
    }

    bootstrap_timeline = {
      group = "bootstrap"

      query = <<-QUERY
        fields @timestamp, @logStream, @message
        | sort @timestamp desc
        | limit 200
      QUERY
    }

    application_errors = {
      group = "application"

      query = <<-QUERY
        fields @timestamp, @logStream, @message
        | filter @message like /(?i)(error|panic|fatal|exception)/
        | sort @timestamp desc
        | limit 100
      QUERY
    }

    errors_by_instance = {
      group = "application"

      query = <<-QUERY
        fields @timestamp, @logStream, @message
        | filter @message like /(?i)(error|panic|fatal)/
        | stats count(*) as errors by @logStream
        | sort errors desc
      QUERY
    }

    system_incidents = {
      group = "system"

      query = <<-QUERY
        fields @timestamp, @logStream, @message
        | sort @timestamp desc
        | limit 100
      QUERY
    }

    application_error_trend = {
      group = "application"

      query = <<-QUERY
        fields @timestamp, @message
        | filter @message like /(?i)(error|panic|fatal)/
        | stats count(*) as errors by bin(5m)
      QUERY
    }
  }
}

resource "aws_cloudwatch_query_definition" "this" {
  for_each = local.log_queries

  name = "${var.project_name}/${var.environment}/${each.key}"

  log_group_names = [
    "/${var.project_name}/${var.environment}/${each.value.group}"
  ]

  query_string = each.value.query
}
