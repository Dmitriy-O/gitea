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
| gitea-plan | Protected plan environment |
| gitea-apply-dev | Main branch |
| gitea-apply-prod | Production environment |

## Inputs

| Name | Type | Required |
|------|------|----------|
| project_name | string | Yes |
| state_bucket_name | string | Yes |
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

## Terraform State Permissions

Each GitHub Actions role has a dedicated inline IAM policy
restricting access to environment-specific Terraform state.

| Permission | Plan | Apply Dev | Apply Prod |
|------------|------|-----------|------------|
| Read dev state | Yes | Yes | No |
| Write dev state | No | Yes | No |
| Read prod state | Yes | No | Yes |
| Write prod state | No | No | Yes |
| Delete state | No | No | No |
| Manage dev locks | Yes | Yes | No |
| Manage prod locks | Yes | No | Yes |
| Access bootstrap state | No | No | No |

Terraform native S3 locking requires GetObject, PutObject
and DeleteObject permissions on the corresponding .tflock
objects.

State files do not receive DeleteObject permissions.

## GitHub Environments

The plan and prod roles use environment-scoped OIDC subjects.

The production environment requires manual approval and
must restrict deployments to the main branch.

The plan environment must prevent untrusted code from
obtaining AWS credentials.

The development role uses the main branch OIDC subject.

## Access Verification

Workflow:

.github/workflows/oidc-access-test.yml

The workflow supports manual execution for:

- plan
- apply-dev
- apply-prod

It verifies:

- AWS OIDC authentication.
- Expected AWS account and role.
- Authorized S3 prefix listing.
- Unauthorized cross-environment prefix listing.
- Restricted bootstrap prefix listing.

Object-level state permissions require separate verification.

## Infrastructure Permissions

State access policies are separate from permissions required
to provision application infrastructure.

Additional service permissions are introduced alongside
their respective infrastructure components.

## Release permissions

The deployment_policy_arns input optionally attaches approved account policies to the matching apply roles. Review the [release controls](../../../../docs/release.md). ACM state read access is limited to the certificate unit. The plan role can read service metadata but cannot read application secret values.
