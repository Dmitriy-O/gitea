variable "project_name" {
  description = "Project identifier."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.project_name))
    error_message = "Invalid project name."
  }
}

variable "environment" {
  description = "Environment hosting the image builder."
  type        = string

  validation {
    condition     = var.environment == "dev"
    error_message = "The shared image builder must run in dev."
  }
}

variable "vpc_id" {
  description = "VPC hosting temporary Packer instances."
  type        = string

  validation {
    condition     = can(regex("^vpc-[0-9a-f]+$", var.vpc_id))
    error_message = "Invalid VPC ID."
  }
}

variable "public_subnet_ids" {
  description = "Public subnets available for Packer builds."
  type        = list(string)

  validation {
    condition = (
      length(var.public_subnet_ids) > 0 &&
      alltrue([
        for id in var.public_subnet_ids :
        can(regex("^subnet-[0-9a-f]+$", id))
      ])
    )

    error_message = "At least one valid public subnet is required."
  }
}

variable "permissions_boundary_arn" {
  description = "Administrative permissions boundary for the Packer builder role."
  type        = string

  validation {
    condition = can(regex(
      "^arn:aws:iam::[0-9]{12}:policy/GiteaImageBuilderBoundary$",
      var.permissions_boundary_arn
    ))

    error_message = "A valid Gitea image builder permissions boundary is required."
  }
}

variable "manage_dev_boundary" {
  description = "Create the dev policy boundary in an operator-managed installation."
  type        = bool
  default     = false
}
