resource "aws_iam_role" "github" {
  for_each = local.github_roles

  name        = "${var.project_name}-${each.key}"
  description = each.value.description

  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "GitHubActionsOIDC"
        Effect = "Allow"

        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "${local.oidc_issuer}:aud" = var.oidc_client_id
            "${local.oidc_issuer}:sub" = "${local.repository_subject}:${each.value.subject}"
          }
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${each.key}"
  }
}
