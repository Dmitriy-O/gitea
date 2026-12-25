locals {
  overview = [
    {
      title = "ALB requests and errors"
      metrics = [for metric in ["RequestCount", "HTTPCode_ELB_4XX_Count", "HTTPCode_Target_4XX_Count", "HTTPCode_ELB_5XX_Count", "HTTPCode_Target_5XX_Count"] :
        ["AWS/ApplicationELB", metric, "LoadBalancer", var.alb_arn_suffix, { stat = "Sum" }]
      ]
    },
    {
      title = "Target latency (seconds)"
      metrics = [for percentile in ["p50", "p95", "p99"] :
        ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.alb_arn_suffix, { stat = percentile }]
      ]
    },
    {
      title = "Auto Scaling capacity"
      metrics = [for metric in ["GroupDesiredCapacity", "GroupInServiceInstances", "GroupMaxSize"] :
        ["AWS/AutoScaling", metric, "AutoScalingGroupName", var.autoscaling_group_name, { stat = "Average" }]
      ]
    },
    {
      title = "EFS throughput and I/O limit"
      metrics = [
        ["AWS/EFS", "MeteredIOBytes", "FileSystemId", var.efs_id, { stat = "Sum", id = "io", visible = false }],
        [{ expression = "io/PERIOD(io)", label = "Metered bytes/s" }],
        ["AWS/EFS", "PercentIOLimit", "FileSystemId", var.efs_id, { stat = "Maximum", yAxis = "right" }]
      ]
    }
  ]
  overview_widgets = [for index, widget in local.overview : {
    type   = "metric"
    width  = 12
    height = 6
    x      = index % 2 * 12
    y      = floor(index / 2) * 6
    properties = merge(widget, {
      region = local.region
      view   = "timeSeries"
      period = 60
    })
  }]
}
