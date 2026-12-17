locals {
  nat_azs = (
    var.nat_mode == "disabled" ? toset([]) :
    var.nat_mode == "single" ? toset([var.availability_zones[0]]) :
    toset(var.availability_zones)
  )

  nat_routes = {
    for az in var.availability_zones :
    az => (
      var.nat_mode == "single" ?
      var.availability_zones[0] :
      az
    )
    if var.nat_mode != "disabled"
  }
}

resource "aws_eip" "nat" {
  for_each = local.nat_azs

  domain = "vpc"

  tags = {
    Name = "${local.name_prefix}-nat-${each.key}-eip"
  }
}

resource "aws_nat_gateway" "this" {
  for_each = local.nat_azs

  allocation_id = aws_eip.nat[each.key].id

  subnet_id = aws_subnet.this[
    "public-${each.key}"
  ].id

  connectivity_type = "public"

  depends_on = [
    aws_internet_gateway.this
  ]

  tags = {
    Name = "${local.name_prefix}-nat-${each.key}"
  }
}

resource "aws_route" "application_internet" {
  for_each = local.nat_routes

  route_table_id = aws_route_table.application[
    "app-${each.key}"
  ].id

  destination_cidr_block = "0.0.0.0/0"

  nat_gateway_id = aws_nat_gateway.this[each.value].id
}
