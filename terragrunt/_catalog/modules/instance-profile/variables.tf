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

variable "s3_bucket_arn" {
  description = "Gitea application object storage bucket ARN."
  type        = string
}

variable "efs_file_system_arn" {
  description = "Gitea repository EFS file system ARN."
  type        = string
}

variable "efs_access_point_arn" {
  description = "Gitea EFS access point ARN."
  type        = string
}

variable "cache_secret_arn" {
  description = "Valkey authentication secret ARN."
  type        = string
}

variable "application_secret_arns" {
  description = "Additional application-specific secret ARNs."
  type        = list(string)
  default     = []
}

variable "manage_dev_boundary" {
  description = "Create the dev policy boundary in an operator-managed installation."
  type        = bool
  default     = false
}
