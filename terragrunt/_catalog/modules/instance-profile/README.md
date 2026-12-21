# Gitea EC2 Instance Profile

## Purpose

This module provisions the runtime IAM identity for Gitea
EC2 instances without embedding static AWS credentials.

## Resources

- EC2 IAM role
- IAM instance profile
- Storage IAM policy
- Configuration IAM policy
- Session Manager IAM policy
- Observability IAM policy

## Storage permissions

The application can manage objects in its dedicated S3 bucket.

EFS access requires encrypted transport and the designated
access point.

Root-level EFS client access is not granted by this role.

## Configuration

Application configuration is retrieved from the environment-specific
SSM Parameter Store namespace.

Secrets Manager permissions are restricted to explicitly supplied
secret ARNs.

The RDS master secret is intentionally excluded from the runtime role.

## Systems Manager

The role includes permissions for basic Session Manager connectivity.
Administrative access requires separate operator permissions and
network connectivity to the relevant AWS APIs.

## Observability

Instances can create log streams and publish logs to predefined
CloudWatch log groups.

Custom metrics are restricted to an environment-specific namespace.

Log groups are provisioned separately.

## Dependencies

- Storage: S3 bucket ARN
- Storage: EFS file system ARN
- Storage: EFS access point ARN
- Cache: authentication secret ARN

Mock outputs are permitted for validation and planning only.

## Validation

    cd terragrunt/environments/dev/instance-profile
    terragrunt run -- validate
    terragrunt run -- plan

## Deployment

Deploy storage and cache dependencies before applying this unit.

    terragrunt run -- apply

## Security

The EC2 role does not require static AWS access keys.

The role is intended to be attached through an EC2 launch
template with IMDSv2 enforcement.

When manage_dev_boundary is enabled on a fresh dev account, Terraform derives the ceiling from the same scoped policy documents as the role. Keep it disabled for an existing externally managed boundary.
