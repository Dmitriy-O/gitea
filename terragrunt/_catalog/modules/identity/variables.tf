variable "project_name" {
  description = "Project name used for resource naming."
  type        = string

  validation {
    condition = can(
      regex("^[a-z][a-z0-9-]{1,39}$", var.project_name)
    )

    error_message = "Project name must contain 2-40 lowercase letters, digits or hyphens and start with a letter."
  }
}

variable "github_oidc_url" {
  description = "Trusted GitHub Actions OIDC issuer URL."
  type        = string
  default     = "https://token.actions.githubusercontent.com"

  validation {
    condition = (
      var.github_oidc_url == "https://token.actions.githubusercontent.com"
    )

    error_message = "Only the official GitHub Actions OIDC issuer is allowed."
  }
}

variable "oidc_client_id" {
  description = "Expected audience for AWS STS."
  type        = string
  default     = "sts.amazonaws.com"

  validation {
    condition     = var.oidc_client_id == "sts.amazonaws.com"
    error_message = "Only the AWS STS audience is supported."
  }
}

variable "github_owner" {
  description = "GitHub repository owner."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9-]+$", var.github_owner))
    error_message = "Invalid GitHub owner."
  }
}

variable "github_repository" {
  description = "GitHub repository name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "Invalid GitHub repository name."
  }
}

variable "github_owner_id" {
  description = "Immutable GitHub owner identifier."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_owner_id))
    error_message = "GitHub owner ID must be numeric."
  }
}

variable "github_repository_id" {
  description = "Immutable GitHub repository identifier."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_id))
    error_message = "GitHub repository ID must be numeric."
  }
}

variable "state_bucket_name" {
  description = "Name of the S3 bucket used for Terraform remote state."
  type        = string
  nullable    = false

  validation {
    condition = (
      length(var.state_bucket_name) >= 3 &&
      length(var.state_bucket_name) <= 63 &&
      can(regex(
        "^[a-z0-9][a-z0-9-]*[a-z0-9]$",
        var.state_bucket_name
      ))
    )

    error_message = "The state bucket name must follow the project S3 naming convention."
  }
}
