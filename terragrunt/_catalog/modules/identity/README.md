# GitHub Actions OIDC Identity

## Overview

This Terraform module establishes federated authentication between
GitHub Actions and AWS using OpenID Connect.

GitHub Actions obtains temporary AWS credentials through AWS STS
without storing long-lived AWS access keys in GitHub Secrets.

## Resources

- GitHub Actions IAM OIDC provider.
- Terraform plan IAM role.
- Development deployment IAM role.
- Production deployment IAM role.

## Trust Relationships

| Role | Authorized GitHub context |
|------|---------------------------|
| gitea-plan | Pull request |
| gitea-apply-dev | Main branch |
| gitea-apply-prod | Production environment |

## Inputs

| Name | Type | Required |
|------|------|----------|
| project_name | string | Yes |
| github_owner | string | Yes |
| github_repository | string | Yes |
| github_owner_id | string | Yes |
| github_repository_id | string | Yes |
| github_oidc_url | string | No |
| oidc_client_id | string | No |

## Outputs

| Name | Description |
|------|-------------|
| oidc_provider_arn | IAM OIDC provider ARN |
| oidc_provider_url | GitHub OIDC issuer URL |
| oidc_issuer | OIDC issuer hostname |
| oidc_client_ids | Supported audiences |
| github_role_arns | IAM role ARNs |
| github_role_names | IAM role names |

## Deployment

Run from the repository root.

```bash
source .env
cd terragrunt/bootstrap/identity

terragrunt run -- init
terragrunt run -- validate
terragrunt run -- plan
terragrunt run -- apply
```

## Verification

```bash
terragrunt run -- state list
terragrunt run -- output
terragrunt run -- plan
```

The OIDC authentication workflow verifies the AWS account and
development role identity through AWS STS.

## Security

- Exact GitHub repository and owner identifiers.
- Restricted OIDC audience and subject claims.
- Separate plan and deployment roles.
- Maximum role session duration of one hour.
- OIDC provider destruction protection.

Production deployments require a protected GitHub environment
with manual approval and deployment branch restrictions.

Untrusted pull request code must not receive AWS credentials.

IAM resource permissions are managed separately from role trust
relationships.
