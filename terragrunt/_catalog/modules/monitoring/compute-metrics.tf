locals {
  compute_metrics = {
    ec2_cpu_high = {
      title       = "EC2 CPU utilization"
      description = "Application instances are experiencing high CPU utilization."
      namespace   = "AWS/EC2"
      metric      = "CPUUtilization"
      statistic   = "Average"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = var.cpu_threshold
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = local.asg_dimensions
      missing     = "missing"
    }

    ec2_status_failed = {
      title       = "EC2 status checks"
      description = "An application instance failed an EC2 status check."
      namespace   = "AWS/EC2"
      metric      = "StatusCheckFailed"
      statistic   = "Maximum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 1
      period      = 60
      evaluations = 2
      datapoints  = 2
      dimensions  = local.asg_dimensions
      missing     = "missing"
    }
  }
}
