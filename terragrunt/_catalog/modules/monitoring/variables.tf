variable "project_name" {
  description = "Project name."
  type        = string
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Environment must be dev or prod."
  }
}

variable "autoscaling_group_name" {
  description = "Application Auto Scaling Group name."
  type        = string
}

variable "alb_arn_suffix" {
  description = "Application Load Balancer CloudWatch dimension."
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Target group CloudWatch dimension."
  type        = string
}

variable "database_identifier" {
  description = "RDS PostgreSQL instance identifier."
  type        = string
}

variable "cache_cluster_ids" {
  description = "Individual Valkey cache cluster identifiers."
  type        = set(string)

  validation {
    condition     = length(var.cache_cluster_ids) > 0
    error_message = "At least one cache cluster is required."
  }
}

variable "alert_email" {
  description = "Optional email address for operational notifications."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition = (
      var.alert_email == null ||
      can(regex("^[^@ ]+@[^@ ]+\\.[^@ ]+$", var.alert_email))
    )

    error_message = "A valid email address is required."
  }
}

variable "cpu_threshold" {
  description = "CPU utilization alarm threshold."
  type        = number
  default     = 80

  validation {
    condition     = var.cpu_threshold > 0 && var.cpu_threshold <= 100
    error_message = "CPU threshold must be between 0 and 100."
  }
}

variable "database_free_storage_gib" {
  description = "Minimum available PostgreSQL storage in GiB."
  type        = number
  default     = 5

  validation {
    condition     = var.database_free_storage_gib > 0
    error_message = "Storage threshold must be positive."
  }
}

variable "database_free_memory_mib" {
  description = "Minimum available PostgreSQL memory in MiB."
  type        = number
  default     = 128

  validation {
    condition     = var.database_free_memory_mib > 0
    error_message = "Memory threshold must be positive."
  }
}

variable "cache_memory_threshold" {
  description = "Valkey memory utilization threshold."
  type        = number
  default     = 80

  validation {
    condition = (
      var.cache_memory_threshold > 0 &&
      var.cache_memory_threshold <= 100
    )

    error_message = "Memory threshold must be between 0 and 100."
  }
}

variable "enable_agent_heartbeat_alarm" {
  description = "Enable missing telemetry detection when application instances are expected to run."
  type        = bool
  default     = false
}

variable "efs_id" {
  description = "Repository file system dimension."
  type        = string
}

variable "max_size" {
  description = "Configured ASG capacity ceiling."
  type        = number
}

variable "connection_threshold" {
  description = "RDS connection warning level for the selected instance size."
  type        = number
}
