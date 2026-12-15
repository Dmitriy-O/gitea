variable "bucket_name" {
  description = "Name of the S3 bucket used to store Terraform state."
  type        = string

  validation {
    condition = (
      length(var.bucket_name) >= 3 &&
      length(var.bucket_name) <= 63 &&
      can(regex("^[a-z0-9][a-z0-9.-]*[a-z0-9]$", var.bucket_name))
    )
    error_message = "Use 3 to 63 lowercase letters, digits, dots or hyphens, starting and ending with a letter or digit."
  }
}
