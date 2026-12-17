# Gitea Storage Module

## Purpose

This module provisions shared repository storage and private
object storage for Gitea deployments.

## Architecture

Amazon EFS provides persistent shared storage for Git repositories.
Multiple application instances can access the same repositories
across Availability Zones.

Amazon S3 provides object storage for application data such as
attachments, avatars, LFS objects and release assets.

Application-level S3 configuration is managed separately.

## Resources

- Encrypted regional EFS file system
- EFS mount target per application Availability Zone
- EFS access point
- EFS file system policy
- Private S3 bucket
- S3 versioning
- S3 server-side encryption
- S3 public access block
- S3 ownership controls
- S3 lifecycle configuration
- S3 bucket policy

## Dependencies

The module requires:

- Application subnet IDs grouped by Availability Zone
- EFS security group ID
- Project name
- Environment name
- Git UID and GID

Terragrunt retrieves infrastructure dependencies from the
network and security-groups units.

## Security

- EFS encryption at rest
- EFS transport encryption requirement
- Dedicated POSIX identity for Git repositories
- Private S3 object storage
- S3 server-side encryption
- Public access blocked
- TLS-only S3 bucket policy

Application instances must mount EFS using TLS, IAM authorization
and the designated access point.

Runtime IAM permissions are managed separately.

## Deployment

Run from the repository root:

    cd terragrunt/environments/dev/storage
    terragrunt run -- validate
    terragrunt run -- plan
    terragrunt run -- apply

## Verification

    terragrunt run -- state list
    terragrunt run -- output
    terragrunt run -- plan

Verify that both EFS mount targets are available and associated
with the expected security group.

## Destruction

    terragrunt run -- destroy

Removing storage can permanently destroy repository data.

The S3 bucket uses force_destroy=false. All object versions and
delete markers must be handled explicitly before deleting a
non-empty bucket.

Back up required data before destroying the environment.
