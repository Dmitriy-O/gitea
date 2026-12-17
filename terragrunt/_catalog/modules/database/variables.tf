variable "project_name" {
  description = "Project identifier."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.project_name))
    error_message = "Project name must be lowercase."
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

variable "subnet_ids" {
  description = "Private database subnet IDs."
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "At least two distinct database subnets are required."
  }
}

variable "security_group_id" {
  description = "Database security group ID."
  type        = string

  validation {
    condition     = can(regex("^sg-[0-9a-f]+$", var.security_group_id))
    error_message = "A valid security group ID is required."
  }
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
}

variable "engine_version" {
  description = "PostgreSQL engine version."
  type        = string
}

variable "allocated_storage" {
  description = "Allocated database storage in GiB."
  type        = number

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "Storage must be at least 20 GiB."
  }
}

variable "multi_az" {
  description = "Enable Multi-AZ deployment."
  type        = bool
}

variable "backup_retention_period" {
  description = "Automated backup retention in days."
  type        = number

  validation {
    condition = (
      var.backup_retention_period >= 1 &&
      var.backup_retention_period <= 35
    )
    error_message = "Backup retention must be between 1 and 35 days."
  }
}

variable "deletion_protection" {
  description = "Protect the database against accidental deletion."
  type        = bool
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot during deletion."
  type        = bool
}
