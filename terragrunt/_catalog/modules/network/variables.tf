variable "project_name" {
  description = "Project name used for resource naming."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,39}$", var.project_name))
    error_message = "Invalid project name."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Environment must be dev or prod."
  }
}

variable "vpc_cidr" {
  description = "Private IPv4 CIDR block assigned to the VPC."
  type        = string

  validation {
    condition = try(
      can(cidrnetmask(var.vpc_cidr)) &&
      endswith(var.vpc_cidr, "/16") &&
      startswith(var.vpc_cidr, "10.") &&
      cidrhost(var.vpc_cidr, 0) == split("/", var.vpc_cidr)[0],
      false
    )

    error_message = "Provide a canonical /16 network within 10.0.0.0/8."
  }
}

variable "availability_zones" {
  description = "Two availability zones used by the network."
  type        = list(string)

  validation {
    condition = (
      length(var.availability_zones) == 2 &&
      length(distinct(var.availability_zones)) == 2 &&
      alltrue([
        for az in var.availability_zones :
        can(regex("^us-east-1[a-z]$", az))
      ])
    )

    error_message = "Provide two distinct availability zones in us-east-1."
  }
}

variable "nat_mode" {
  description = "NAT deployment strategy: disabled, single or per_az."
  type        = string
  default     = "disabled"

  validation {
    condition = contains(
      ["disabled", "single", "per_az"],
      var.nat_mode
    )

    error_message = "NAT mode must be disabled, single or per_az."
  }
}
