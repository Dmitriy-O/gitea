variable "budget_name" {
  description = "Name of the AWS monthly budget"
  type        = string
}

variable "limit_amount" {
  description = "Monthly budget limit in USD"
  type        = number

  validation {
    condition     = var.limit_amount > 0
    error_message = "Budget limit must be greater than zero."
  }
}

variable "notification_email" {
  description = "Email address for budget notifications"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[^@ ]+@[^@ ]+\\.[^@ ]+$", var.notification_email))
    error_message = "Provide a valid email address."
  }
}

variable "thresholds" {
  description = "Budget notification thresholds in percent"
  type        = set(number)
  default     = [50, 80, 100]

  validation {
    condition = (
      length(var.thresholds) > 0 &&
      length(var.thresholds) <= 9 &&
      alltrue([
        for threshold in var.thresholds :
        threshold > 0 && threshold <= 100
      ])
    )
    error_message = "Provide 1 to 9 thresholds between 0 and 100 percent, excluding zero."
  }
}
