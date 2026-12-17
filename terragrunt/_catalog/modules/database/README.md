# Gitea PostgreSQL Database Module

## Purpose

This module provisions a private Amazon RDS PostgreSQL database
for Gitea application metadata.

## Resources

- RDS PostgreSQL instance
- Database subnet group
- Custom PostgreSQL parameter group
- RDS-managed master credentials in AWS Secrets Manager

## Environment configuration

| Setting | Dev | Prod |
|---|---|---|
| Engine | PostgreSQL 17.12 | PostgreSQL 17.12 |
| Instance | db.t4g.micro | db.t4g.small |
| Storage | 20 GiB | 50 GiB |
| Storage type | gp3 | gp3 |
| Multi-AZ | Disabled | Enabled |
| Backup retention | 1 day | 7 days |
| Encryption | Enabled | Enabled |
| Public access | Disabled | Disabled |
| TLS | Required | Required |
| Deletion protection | Disabled | Enabled |

## Dependencies

The database depends on outputs from the network and
security-groups Terragrunt units.

Database subnet IDs are supplied by the network module.
Database security group ID is supplied by the security-groups module.

## Security

- Private database subnets
- No public database endpoint access
- Encrypted storage
- Mandatory TLS connections
- RDS-managed master password
- No plaintext master password supplied to Terraform

The application must use a dedicated PostgreSQL user with
restricted permissions instead of the master account.

## Production safeguards

Terraform lifecycle preconditions enforce:

- Multi-AZ deployment
- Deletion protection
- Final snapshots
- At least seven days of automated backup retention

## Validation

Run from the repository root:

    cd terragrunt/environments/dev/database
    terragrunt run -- validate
    terragrunt run -- plan

## Deployment

    terragrunt run -- apply

## Destruction

    terragrunt run -- destroy

Production deletion protection must be explicitly disabled
through a reviewed configuration change before destruction.

The final snapshot identifier must be unique before repeated
production destruction operations.
