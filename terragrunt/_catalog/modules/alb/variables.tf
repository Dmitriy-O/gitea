variable "project_name" {
  description = "Project name used for resource naming."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,15}$", var.project_name))
    error_message = "Project name must be 2-16 lowercase characters."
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

variable "vpc_id" {
  description = "VPC containing the application infrastructure."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets in different availability zones."
  type        = list(string)

  validation {
    condition     = length(distinct(var.public_subnet_ids)) >= 2
    error_message = "At least two distinct public subnets are required."
  }
}

variable "security_group_id" {
  description = "Security group attached to the ALB."
  type        = string
}

variable "certificate_arn" {
  description = "ACM certificate ARN. Optional for dev."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition = (
      var.certificate_arn == null ||
      can(regex(
        "^arn:aws:acm:us-east-1:[0-9]{12}:certificate/[0-9a-f-]{36}$",
        var.certificate_arn
      ))
    )

    error_message = "Invalid ACM certificate ARN."
  }
}

variable "application_port" {
  description = "Internal Gitea HTTP port."
  type        = number
  default     = 3000

  validation {
    condition     = var.application_port >= 1 && var.application_port <= 65535
    error_message = "Application port must be between 1 and 65535."
  }
}

variable "health_check_path" {
  description = "Gitea application health check endpoint."
  type        = string
  default     = "/api/healthz"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "Health check path must start with a slash."
  }
}

variable "deletion_protection" {
  description = "Protect the ALB from accidental deletion."
  type        = bool
  default     = false
}

variable "idle_timeout" {
  description = "ALB idle connection timeout in seconds."
  type        = number
  default     = 120

  validation {
    condition     = var.idle_timeout >= 1 && var.idle_timeout <= 4000
    error_message = "Idle timeout must be between 1 and 4000 seconds."
  }
}

variable "dev_client_cidr" {
  description = "Trusted IPv4 address for dev ALB testing."
  type        = string
  default     = null

  validation {
    condition = (
      var.dev_client_cidr == null ||
      (
        can(cidrnetmask(var.dev_client_cidr)) &&
        endswith(var.dev_client_cidr, "/32")
      )
    )

    error_message = "Dev access requires a single IPv4 /32 address."
  }
}
