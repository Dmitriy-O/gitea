terraform {
  required_version = ">= 1.11, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}

variable "logs_json" {
  type        = string
  description = "Reviewed DEV log-group and diagnostics permissions."
}

variable "db_json" {
  type        = string
  description = "Reviewed database initializer operator permissions."
}

variable "boundary_json" {
  type        = string
  description = "Administrator-reviewed database initialization boundary, generated from existing DEV secret ARNs."
  validation {
    condition     = try(length(jsondecode(var.boundary_json).Statement) == 3, false)
    error_message = "Run make access-plan with the existing DEV backend."
  }
}

resource "aws_iam_policy" "db_boundary" {
  name   = "gitea-dev-db-init-boundary"
  policy = var.boundary_json
}

resource "aws_iam_group_policy" "operations" {
  name  = "GiteaDevRuntimeOperations"
  group = "GiteaDevOperators"
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = concat(jsondecode(var.logs_json).Statement, jsondecode(var.db_json).Statement)
  })

  depends_on = [aws_iam_policy.db_boundary]
}
