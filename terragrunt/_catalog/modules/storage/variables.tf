variable "project_name" {
  description = "Project identifier."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,19}$", var.project_name))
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

variable "application_subnets" {
  description = "Application subnet IDs indexed by availability zone."
  type        = map(string)

  validation {
    condition = (
      length(var.application_subnets) == 2 &&
      length(distinct(values(var.application_subnets))) == 2 &&
      alltrue([
        for id in values(var.application_subnets) :
        can(regex("^subnet-([0-9a-f]{8}|[0-9a-f]{17})$", id))
      ])
    )

    error_message = "Provide two distinct application subnet IDs."
  }
}

variable "efs_security_group_id" {
  description = "Security group attached to EFS mount targets."
  type        = string

  validation {
    condition = can(
      regex("^sg-([0-9a-f]{8}|[0-9a-f]{17})$", var.efs_security_group_id)
    )

    error_message = "Invalid EFS security group ID."
  }
}

variable "git_uid" {
  description = "Linux UID of the Gitea git user."
  type        = number
  default     = 1001

  validation {
    condition     = var.git_uid >= 1000 && floor(var.git_uid) == var.git_uid
    error_message = "Git UID must be an integer of at least 1000."
  }
}

variable "git_gid" {
  description = "Linux GID of the Gitea git group."
  type        = number
  default     = 1001

  validation {
    condition     = var.git_gid >= 1000 && floor(var.git_gid) == var.git_gid
    error_message = "Git GID must be an integer of at least 1000."
  }
}

variable "force_destroy" {
  description = "Allow removal of non-empty application buckets in disposable environments."
  type        = bool
  default     = false
}
