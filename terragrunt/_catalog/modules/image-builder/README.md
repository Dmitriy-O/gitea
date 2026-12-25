# Gitea Image Builder Infrastructure

## Purpose

This module provisions the AWS resources required by temporary
Packer EC2 instances during Golden AMI builds.

The same AMI is intended to be promoted between environments
without rebuilding it for production.

## Resources

- EC2 IAM role
- IAM permissions boundary association
- EC2 instance profile
- Session Manager permissions
- Dedicated security group
- Outbound HTTPS security group rule

## Network design

The temporary builder runs in a public subnet with a temporary
public IPv4 address.

No inbound security group rules are configured.

Packer establishes an SSH tunnel through AWS Systems Manager
Session Manager.

Outbound HTTPS is permitted for AWS APIs, package repositories
and Gitea binary downloads.

## Security

The builder role is separate from the Gitea application role.

Its permissions boundary limits the role to basic Systems Manager
connectivity.

The builder does not require access to application secrets,
repository storage or database credentials.

## Dependencies

- Existing VPC
- Public subnets
- Administratively provisioned IAM permissions boundary

## Deployment

    cd terragrunt/environments/dev/image-builder
    terragrunt run -- plan
    terragrunt run -- apply

## Packer integration

    terragrunt run -- output -json packer_inputs

The resulting JSON is supplied to Packer as an environment-specific
variable file.

Generated infrastructure variable files must not be committed.

## Destruction

    terragrunt run -- destroy

Do not destroy the builder infrastructure during an active AMI build.

AMI registration and EBS snapshot lifecycle are managed separately.

## Image provisioning

The Packer build now uploads the Ansible directory and Gitea custom assets. Python 3.12 runs the pinned controller in a virtual environment. System packages use the native Amazon Linux dnf interpreter. See the [root setup guide](../../../../README.md).

When manage_dev_boundary is enabled for a fresh account, Terraform provisions the builder ceiling from its SSM policy. The default uses the externally managed permissions_boundary_arn.
