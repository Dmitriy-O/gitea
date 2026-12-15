output "oidc_provider_arn" {
  description = "ARN of the GitHub Actions OIDC provider."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "oidc_provider_url" {
  description = "Full HTTPS URL of the GitHub OIDC provider."
  value       = var.github_oidc_url
}

output "oidc_issuer" {
  description = "OIDC issuer hostname used in IAM trust policies."
  value       = trimprefix(var.github_oidc_url, "https://")
}

output "oidc_client_ids" {
  description = "Allowed OIDC audiences."
  value       = aws_iam_openid_connect_provider.github.client_id_list
}

output "github_role_arns" {
  description = "GitHub Actions IAM role ARNs."

  value = {
    for key, role in aws_iam_role.github :
    key => role.arn
  }
}

output "github_role_names" {
  description = "GitHub Actions IAM role names."

  value = {
    for key, role in aws_iam_role.github :
    key => role.name
  }
}
