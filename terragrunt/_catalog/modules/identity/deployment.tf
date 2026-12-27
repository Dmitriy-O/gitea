# The account administrator approves managed policies separately. Never silently
# upgrade the existing network-only role to an account administrator.
variable "deployment_policy_arns" {
  description = "Pre-approved customer managed policies for each deployment role."
  type        = map(set(string))
  default     = {}
  validation {
    condition = alltrue([for env, policies in var.deployment_policy_arns :
      contains(["dev", "prod"], env) && alltrue([for arn in policies :
        startswith(arn, "arn:aws:iam::047472448571:policy/gitea-${env}-")
      ])
    ])
    error_message = "Use matching environment policies from this account."
  }
}

resource "aws_iam_role_policy_attachment" "deployment" {
  for_each = merge({}, [for env, policies in var.deployment_policy_arns : {
    for arn in policies : arn => env
  }]...)
  role       = aws_iam_role.github["apply-${each.value}"].name
  policy_arn = each.key
}
