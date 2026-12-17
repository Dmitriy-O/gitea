data "aws_region" "current" {}

resource "aws_vpc_endpoint" "s3" {
  vpc_id = aws_vpc.this.id

  service_name = "com.amazonaws.${data.aws_region.current.region}.s3"

  vpc_endpoint_type = "Gateway"

  route_table_ids = [
    for rt in aws_route_table.application : rt.id
  ]

  tags = {
    Name = "${local.name_prefix}-s3-endpoint"
  }
}
