locals {
  alb_metrics = {
    alb_unhealthy_targets = {
      title       = "Unhealthy application targets"
      description = "At least one registered target is unhealthy."
      namespace   = "AWS/ApplicationELB"
      metric      = "UnHealthyHostCount"
      statistic   = "Minimum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 1
      period      = 60
      evaluations = 3
      datapoints  = 2
      dimensions  = local.alb_dimensions
      missing     = "missing"
    }

    alb_no_healthy_targets = {
      title       = "Healthy application targets"
      description = "No healthy application targets are available or metrics are absent."
      namespace   = "AWS/ApplicationELB"
      metric      = "HealthyHostCount"
      statistic   = "Maximum"
      comparison  = "LessThanThreshold"
      threshold   = 1
      period      = 60
      evaluations = 3
      datapoints  = 3
      dimensions  = local.alb_dimensions
      missing     = "breaching"
    }

    alb_target_errors = {
      title       = "Application HTTP 5XX errors"
      description = "Gitea returned multiple server-side HTTP errors."
      namespace   = "AWS/ApplicationELB"
      metric      = "HTTPCode_Target_5XX_Count"
      statistic   = "Sum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 5
      period      = 300
      evaluations = 1
      datapoints  = 1
      dimensions  = local.alb_dimensions
      missing     = "notBreaching"
    }

    alb_latency = {
      title       = "Application response time"
      description = "Average target response time exceeds two seconds."
      namespace   = "AWS/ApplicationELB"
      metric      = "TargetResponseTime"
      statistic   = "Average"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 2
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = local.alb_dimensions
      missing     = "notBreaching"
    }
  }
}
