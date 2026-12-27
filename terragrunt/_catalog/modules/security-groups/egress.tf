resource "aws_vpc_security_group_egress_rule" "internal" {
  for_each = local.internal_connections

  security_group_id = aws_security_group.this[
    each.value.source
  ].id

  referenced_security_group_id = aws_security_group.this[
    each.value.destination
  ].id

  description = each.value.description

  ip_protocol = "tcp"
  from_port   = each.value.port
  to_port     = each.value.port

  tags = {
    Name = "${local.name_prefix}-${each.key}-egress"
  }
}

# Temporary exception: runtime requires HTTPS access to AWS APIs.
# Replace unrestricted destinations with endpoints and controlled egress.
#trivy:ignore:AWS-0104:exp:2027-01-15
resource "aws_vpc_security_group_egress_rule" "app_https" {
  security_group_id = aws_security_group.this["app"].id

  description = "HTTPS access to AWS services and external integrations"

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443

  tags = {
    Name = "${local.name_prefix}-app-https-egress"
  }
}
