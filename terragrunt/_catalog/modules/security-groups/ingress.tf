resource "aws_vpc_security_group_ingress_rule" "alb_public" {
  for_each = {
    http  = 80
    https = 443
  }

  security_group_id = aws_security_group.this["alb"].id

  description = "Public ${each.key} traffic"

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = each.value
  to_port     = each.value

  tags = {
    Name = "${local.name_prefix}-alb-${each.key}"
  }
}

resource "aws_vpc_security_group_ingress_rule" "internal" {
  for_each = local.internal_connections

  security_group_id = aws_security_group.this[
    each.value.destination
  ].id

  referenced_security_group_id = aws_security_group.this[
    each.value.source
  ].id

  description = each.value.description

  ip_protocol = "tcp"
  from_port   = each.value.port
  to_port     = each.value.port

  tags = {
    Name = "${local.name_prefix}-${each.key}-ingress"
  }
}
