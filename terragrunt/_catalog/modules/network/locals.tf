locals {
  name_prefix = "${var.project_name}-${var.environment}"

  subnet_tiers = {
    public   = 0
    app      = 10
    database = 20
  }

  subnets = merge([
    for tier, offset in local.subnet_tiers : {
      for index, az in var.availability_zones :
      "${tier}-${az}" => {
        tier       = tier
        az         = az
        cidr_block = cidrsubnet(var.vpc_cidr, 8, offset + index)
      }
    }
  ]...)

  application_route_tables = {
    for az in var.availability_zones :
    "app-${az}" => az
  }
}
