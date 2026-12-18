variable "aws_region" {
  type        = string
  description = "AWS region used for image builds."
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Project identifier."
  default     = "gitea"
}

variable "instance_type" {
  type        = string
  description = "Temporary EC2 builder instance type."
  default     = "t3.micro"
}

variable "gitea_version" {
  type        = string
  description = "Pinned Gitea release version."

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.gitea_version))
    error_message = "Use an explicit semantic Gitea version."
  }
}

variable "git_sha" {
  type        = string
  description = "Source Git commit SHA."

  validation {
    condition     = can(regex("^[0-9a-f]{7,40}$", var.git_sha))
    error_message = "A valid Git commit SHA is required."
  }
}

variable "git_uid" {
  type    = number
  default = 1001
}

variable "git_gid" {
  type    = number
  default = 1001
}

variable "builder_subnet_id" {
  type        = string
  description = "Subnet used by the temporary AMI builder."
}

variable "builder_security_group_id" {
  type        = string
  description = "Dedicated AMI builder security group."
}

variable "builder_instance_profile" {
  type        = string
  description = "Instance profile for the temporary AMI builder."
}

variable "gitea_sha256" {
  type        = string
  description = "Expected SHA256 checksum of the Gitea Linux AMD64 binary."

  validation {
    condition     = can(regex("^[a-f0-9]{64}$", var.gitea_sha256))
    error_message = "A valid SHA256 checksum is required."
  }
}
