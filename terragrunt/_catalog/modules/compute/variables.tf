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

variable "ami_id" {
  description = "Approved Gitea Golden AMI ID."
  type        = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]{17}$", var.ami_id))
    error_message = "A valid AMI ID is required."
  }
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}

variable "application_subnet_ids" {
  description = "Private application subnet IDs."
  type        = list(string)

  validation {
    condition     = length(distinct(var.application_subnet_ids)) >= 2
    error_message = "At least two application subnets are required."
  }
}

variable "security_group_id" {
  description = "Application security group ID."
  type        = string
}

variable "instance_profile_name" {
  description = "EC2 application IAM instance profile."
  type        = string
}

variable "target_group_arn" {
  description = "ALB application target group ARN."
  type        = string
}

variable "min_size" {
  description = "Minimum number of instances."
  type        = number
}

variable "max_size" {
  description = "Maximum number of instances."
  type        = number
}

variable "desired_capacity" {
  description = "Initial desired capacity."
  type        = number
}

variable "root_volume_size" {
  description = "Encrypted root EBS volume size in GiB."
  type        = number
  default     = 12

  validation {
    condition     = var.root_volume_size >= 12
    error_message = "Root disk cannot be smaller than the Golden AMI disk."
  }
}

variable "cpu_target" {
  description = "Target average ASG CPU utilization."
  type        = number
  default     = 60

  validation {
    condition     = var.cpu_target > 0 && var.cpu_target < 100
    error_message = "CPU target must be between 0 and 100."
  }
}

variable "health_check_grace_period" {
  description = "Application bootstrap grace period in seconds."
  type        = number
  default     = 300
}

variable "instance_warmup" {
  description = "Default instance warmup in seconds."
  type        = number
  default     = 180
}

variable "user_data" {
  description = "Rendered runtime bootstrap script without embedded secrets."
  type        = string

  validation {
    condition     = startswith(trimspace(var.user_data), "#!") && length(base64encode(var.user_data)) <= 21844
    error_message = "Runtime bootstrap must fit the EC2 16 KiB limit and contain a valid shebang."
  }
}
