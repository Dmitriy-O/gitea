resource "aws_acm_certificate" "this" {
  for_each = var.domains

  domain_name       = each.value
  validation_method = "DNS"
  key_algorithm     = "RSA_2048"

  options {
    certificate_transparency_logging_preference = "ENABLED"
  }

  tags = {
    Name        = "${var.project_name}-${each.key}-certificate"
    Environment = each.key
  }

  lifecycle {
    create_before_destroy = true
  }
}
