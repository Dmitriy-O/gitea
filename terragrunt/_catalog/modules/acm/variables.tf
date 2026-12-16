variable "project_name" {
  description = "Project name used for certificate resource tags."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,39}$", var.project_name))
    error_message = "Invalid project name."
  }
}

variable "domains" {
  description = "Public domain names for development and production."
  type        = map(string)

  validation {
    condition = (
      length(var.domains) == 2 &&
      contains(keys(var.domains), "dev") &&
      contains(keys(var.domains), "prod")
    )

    error_message = "Provide exactly two domains: dev and prod."
  }

  validation {
    condition = alltrue([
      for domain in values(var.domains) :
      length(domain) <= 253 &&
      can(regex("^([a-z0-9]([a-z0-9-]*[a-z0-9])?\\.)+[a-z]{2,}$", domain)) &&
      alltrue([
        for label in split(".", domain) :
        length(label) <= 63
      ])
    ])

    error_message = "Provide valid lowercase domain names without URL schemes or paths."
  }

  validation {
    condition     = length(distinct(values(var.domains))) == 2
    error_message = "Development and production must use different domains."
  }
}
