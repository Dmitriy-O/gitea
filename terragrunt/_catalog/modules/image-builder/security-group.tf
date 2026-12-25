resource "aws_security_group" "builder" {
  name_prefix = "${local.builder_name}-"

  description = "Temporary Packer builders with outbound HTTPS only."

  vpc_id = var.vpc_id

  tags = {
    Name    = local.builder_name
    Purpose = "ImageBuilder"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Temporary exception: Packer requires outbound HTTPS for package downloads.
# Restrict destinations through controlled egress before production use.
#trivy:ignore:AWS-0104:exp:2027-01-15
resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.builder.id

  description = "HTTPS access for AWS APIs and package downloads."

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443

  cidr_ipv4 = "0.0.0.0/0"

  tags = {
    Name    = "${local.builder_name}-https"
    Purpose = "ImageBuilder"
  }
}
