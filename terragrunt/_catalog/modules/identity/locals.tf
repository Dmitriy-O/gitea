locals {
  oidc_issuer = trimprefix(
    var.github_oidc_url,
    "https://"
  )

  repository_subject = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repository}@${var.github_repository_id}"

  github_roles = {
    plan = {
      subject     = "environment:plan"
      description = "GitHub Actions Terraform plan role."
    }

    apply-dev = {
      subject     = "ref:refs/heads/main"
      description = "GitHub Actions development deployment role."
    }

    apply-prod = {
      subject     = "environment:prod"
      description = "GitHub Actions production deployment role."
    }
  }

  state_access = {
    plan = {
      environments = ["dev", "prod"]
      writable     = false
    }

    apply-dev = {
      environments = ["dev"]
      writable     = true
    }

    apply-prod = {
      environments = ["prod"]
      writable     = true
    }
  }

  state_bucket_arn = "arn:aws:s3:::${var.state_bucket_name}"
}
