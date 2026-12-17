output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "IPv4 CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "internet_gateway_id" {
  description = "Internet Gateway ID."
  value       = aws_internet_gateway.this.id
}

output "availability_zones" {
  description = "Availability zones used by the VPC."
  value       = var.availability_zones
}

output "public_subnet_ids" {
  description = "Public subnet IDs ordered by availability zone."

  value = [
    for az in var.availability_zones :
    aws_subnet.this["public-${az}"].id
  ]
}

output "application_subnet_ids" {
  description = "Private application subnet IDs."

  value = [
    for az in var.availability_zones :
    aws_subnet.this["app-${az}"].id
  ]
}

output "database_subnet_ids" {
  description = "Isolated database subnet IDs."

  value = [
    for az in var.availability_zones :
    aws_subnet.this["database-${az}"].id
  ]
}

output "public_route_table_id" {
  description = "Public route table ID."
  value       = aws_route_table.public.id
}

output "application_route_table_ids" {
  description = "Application route table IDs by availability zone."

  value = {
    for az in var.availability_zones :
    az => aws_route_table.application["app-${az}"].id
  }
}

output "database_route_table_id" {
  description = "Database route table ID."
  value       = aws_route_table.database.id
}

output "subnet_cidrs" {
  description = "Calculated CIDR blocks for all subnets."

  value = {
    for key, subnet in local.subnets :
    key => subnet.cidr_block
  }
}
