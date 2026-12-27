# Internet-facing ALB is the designated public entry point.
# Application instances remain in private subnets.
# HTTPS termination is required for public application traffic.
#trivy:ignore:AWS-0053:exp:2027-01-31
resource "aws_lb" "this" {
  name               = local.alb_name
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    var.security_group_id
  ]

  subnets = var.public_subnet_ids

  enable_deletion_protection = var.deletion_protection

  enable_http2 = true

  access_logs {
    bucket  = aws_s3_bucket.logs.id
    enabled = true
  }
  depends_on = [aws_s3_bucket_policy.logs, aws_s3_bucket_server_side_encryption_configuration.logs]

  drop_invalid_header_fields = true

  idle_timeout = var.idle_timeout

  lifecycle {
    precondition {
      condition = (
        var.environment != "prod" ||
        var.deletion_protection
      )

      error_message = "Production ALB requires deletion protection."
    }

    precondition {
      condition = (
        var.environment != "prod" ||
        local.https_enabled
      )

      error_message = "Production ALB requires an ACM certificate."
    }
  }

  tags = {
    Name = local.alb_name
  }
}
