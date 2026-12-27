variable "project_name" {
  description = "Project identifier."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.project_name))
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

variable "engine_version" {
  description = "Valkey engine version."
  type        = string
}

variable "node_type" {
  description = "ElastiCache node instance type."
  type        = string
}

variable "subnet_ids" {
  description = "Private database subnet IDs."
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "At least two distinct subnets are required."
  }
}

variable "security_group_id" {
  description = "Valkey security group ID."
  type        = string

  validation {
    condition     = can(regex("^sg-[0-9a-f]+$", var.security_group_id))
    error_message = "Invalid security group ID."
  }
}

variable "replica_count" {
  description = "Number of read replicas."
  type        = number

  validation {
    condition = (
      var.replica_count >= 0 &&
      var.replica_count <= 5 &&
      floor(var.replica_count) == var.replica_count
    )

    error_message = "Replica count must be an integer from 0 to 5."
  }
}

variable "snapshot_retention_limit" {
  description = "Automatic snapshot retention in days."
  type        = number

  validation {
    condition = (
      var.snapshot_retention_limit >= 0 &&
      var.snapshot_retention_limit <= 35 &&
      floor(var.snapshot_retention_limit) == var.snapshot_retention_limit
    )

    error_message = "Snapshot retention must be between 0 and 35 days."
  }
}


variable "auth_token_version" {
  description = "Increment when rotating the authentication token."
  type        = number
  default     = 1

  validation {
    condition = (
      var.auth_token_version >= 1 &&
      floor(var.auth_token_version) == var.auth_token_version
    )

    error_message = "Token version must be a positive integer."
  }
}

variable "ci_preview" {
  description = "Use an ephemeral placeholder instead of reading the live Valkey token during CI preview."
  type        = bool
  default     = false
}
