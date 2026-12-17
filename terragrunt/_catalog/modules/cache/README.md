# Gitea Valkey Cache Module

## Purpose

This module provisions Amazon ElastiCache for Valkey as a shared
cache, session store and queue backend for Gitea instances.

## Resources

- ElastiCache replication group
- ElastiCache subnet group
- Secrets Manager secret
- Secrets Manager secret version

## Environment configuration

| Setting | Dev | Prod |
|---|---|---|
| Engine | Valkey 8.2 | Valkey 8.2 |
| Node type | cache.t4g.micro | cache.t4g.small |
| Primary nodes | 1 | 1 |
| Replicas | 0 | 1 |
| Multi-AZ | Disabled | Enabled |
| Automatic failover | Disabled | Enabled |
| Encryption at rest | Enabled | Enabled |
| TLS | Required | Required |
| Snapshot retention | 0 days | 7 days |

## Dependencies

- Network module: private database subnet IDs
- Security groups module: Valkey security group ID

## Authentication

The authentication token is generated using an ephemeral
random_password resource.

AWS Secrets Manager stores the authentication token.

Terraform write-only arguments prevent the authentication
token value from being persisted in Terraform state.

The secret ARN is exposed as an output for application
instance IAM permissions.

## Token rotation

Increment auth_token_version to request a token update.

Application credential updates must be coordinated with
the ElastiCache authentication change.

## Validation

    cd terragrunt/environments/dev/cache
    terragrunt run -- validate
    terragrunt run -- plan

## Deployment

    terragrunt run -- apply

## Destruction

    terragrunt run -- destroy

Secrets Manager recovery windows apply after secret deletion.
