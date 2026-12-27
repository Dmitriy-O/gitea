resource "aws_iam_role_policy" "terraform_state" {
  for_each = local.state_access

  name = "${var.project_name}-${each.key}-terraform-state"

  role = aws_iam_role.github[each.key].name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "ReadACMCertificateOutputs"
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${local.state_bucket_arn}/bootstrap/acm/terraform.tfstate"
      },
      {
        Sid    = "ListEnvironmentStateObjects"
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = local.state_bucket_arn

        Condition = {
          StringLike = {
            "s3:prefix" = concat(
              [
                for env in each.value.environments :
                "environments/${env}/*"
              ],
              [
                "bootstrap/acm/*",
                "env:/"
              ]
            )
          }
        }
      },

      {
        Sid    = "AccessTerraformState"
        Effect = "Allow"

        Action = each.value.writable ? [
          "s3:GetObject",
          "s3:PutObject"
          ] : [
          "s3:GetObject"
        ]

        Resource = [
          for env in each.value.environments :
          "${local.state_bucket_arn}/environments/${env}/*/terraform.tfstate"
        ]
      },

      {
        Sid    = "ManageTerraformStateLocks"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = [
          for env in each.value.environments :
          "${local.state_bucket_arn}/environments/${env}/*/terraform.tfstate.tflock"
        ]
      }
    ]
  })
}
