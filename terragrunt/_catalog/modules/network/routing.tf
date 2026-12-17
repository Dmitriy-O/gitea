resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-public-rt"
    Tier = "public"
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table" "application" {
  for_each = local.application_route_tables

  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-${each.key}-rt"
    Tier = "app"
  }
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-database-rt"
    Tier = "database"
  }
}

resource "aws_route_table_association" "public" {
  for_each = {
    for key, subnet in local.subnets :
    key => subnet if subnet.tier == "public"
  }

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "application" {
  for_each = {
    for key, subnet in local.subnets :
    key => subnet if subnet.tier == "app"
  }

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.application[each.key].id
}

resource "aws_route_table_association" "database" {
  for_each = {
    for key, subnet in local.subnets :
    key => subnet if subnet.tier == "database"
  }

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.database.id
}
