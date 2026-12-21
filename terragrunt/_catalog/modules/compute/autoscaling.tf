resource "aws_autoscaling_group" "this" {
  name = "${local.name_prefix}-asg"

  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  vpc_zone_identifier = var.application_subnet_ids

  target_group_arns = [
    var.target_group_arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = var.health_check_grace_period

  default_instance_warmup = var.instance_warmup

  enabled_metrics           = ["GroupDesiredCapacity", "GroupInServiceInstances", "GroupMaxSize"]
  metrics_granularity       = "1Minute"
  min_elb_capacity          = var.min_size
  wait_for_capacity_timeout = "15m"

  launch_template {
    id = aws_launch_template.this.id

    version = tostring(
      aws_launch_template.this.latest_version
    )
  }

  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 100
      max_healthy_percentage = 200

      instance_warmup = var.instance_warmup

      skip_matching = true
      auto_rollback = true
    }
  }

  dynamic "tag" {
    for_each = local.instance_tags

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    ignore_changes = [
      desired_capacity
    ]

    precondition {
      condition = (
        var.min_size >= 1 &&
        var.min_size <= var.desired_capacity &&
        var.desired_capacity <= var.max_size &&
        floor(var.min_size) == var.min_size &&
        floor(var.max_size) == var.max_size &&
        floor(var.desired_capacity) == var.desired_capacity
      )

      error_message = "Capacity must satisfy 1 <= min <= desired <= max using integers."
    }

    precondition {
      condition = (
        var.environment != "prod" ||
        var.min_size >= 2
      )

      error_message = "Production requires at least two application instances."
    }
  }
}
