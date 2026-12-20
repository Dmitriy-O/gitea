locals {
  host_metrics = {
    ec2_memory_high = {
      title       = "EC2 memory utilization"
      description = "Application server memory utilization exceeds 85 percent."
      namespace   = "Gitea/${var.environment}"
      metric      = "mem_used_percent"
      statistic   = "Maximum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 85
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = {}
      missing     = "missing"
    }

    ec2_disk_high = {
      title       = "EC2 root disk utilization"
      description = "Application server root disk utilization exceeds 80 percent."
      namespace   = "Gitea/${var.environment}"
      metric      = "disk_used_percent"
      statistic   = "Maximum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 80
      period      = 300
      evaluations = 3
      datapoints  = 2
      dimensions  = {}
      missing     = "missing"
    }
  }
}
