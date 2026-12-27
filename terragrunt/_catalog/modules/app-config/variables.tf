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

variable "database_address" {
  description = "Private PostgreSQL hostname."
  type        = string
}

variable "database_port" {
  description = "PostgreSQL port."
  type        = number
  default     = 5432
}

variable "database_name" {
  description = "Gitea PostgreSQL database name."
  type        = string
}

variable "database_username" {
  description = "Dedicated Gitea database account."
  type        = string
  default     = "gitea_app"
}

variable "cache_endpoint" {
  description = "Valkey primary endpoint."
  type        = string
}

variable "cache_port" {
  description = "Valkey port."
  type        = number
  default     = 6379
}

variable "s3_bucket_name" {
  description = "Private Gitea object storage bucket."
  type        = string
}

variable "efs_file_system_id" {
  description = "EFS filesystem ID."
  type        = string
}

variable "efs_access_point_id" {
  description = "EFS repository access point."
  type        = string
}

variable "secret_version" {
  description = "Explicit write-only application secret version."
  type        = number
  default     = 1

  validation {
    condition = (
      var.secret_version >= 1 &&
      floor(var.secret_version) == var.secret_version
    )

    error_message = "Secret version must be a positive integer."
  }
}

variable "master_secret_arn" {
  description = "RDS-managed credentials available only to the initialization Lambda."
  type        = string
}

variable "application_subnets" {
  description = "Private subnets with access to PostgreSQL and Secrets Manager."
  type        = list(string)
}

variable "application_sg" {
  description = "Application security group permitted to reach RDS."
  type        = string
}
