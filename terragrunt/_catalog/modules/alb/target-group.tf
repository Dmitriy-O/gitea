resource "aws_lb_target_group" "application" {
  name = local.target_group_name

  port        = var.application_port
  protocol    = "HTTP"
  target_type = "instance"

  vpc_id = var.vpc_id

  deregistration_delay = 60

  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled = true

    protocol = "HTTP"
    port     = "traffic-port"
    path     = var.health_check_path

    matcher = "200"

    interval = 30
    timeout  = 5

    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = local.target_group_name
  }
}
