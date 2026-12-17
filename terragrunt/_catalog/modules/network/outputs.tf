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

output "s3_endpoint_id" {
  description = "S3 Gateway VPC Endpoint ID."
  value       = aws_vpc_endpoint.s3.id
}

output "s3_prefix_list_id" {
  description = "AWS-managed prefix list for regional S3 access."
  value       = aws_vpc_endpoint.s3.prefix_list_id
}


output "nat_gateway_ids" {
  description = "NAT Gateway IDs by availability zone."

  value = {
    for az, nat in aws_nat_gateway.this :
    az => nat.id
  }
}

output "nat_public_ips" {
  description = "NAT Gateway public IPv4 addresses."

  value = {
    for az, eip in aws_eip.nat :
    az => eip.public_ip
  }
}

output "nat_mode" {
  description = "Configured NAT deployment strategy."
  value       = var.nat_mode
}
