# AWS Certificate Manager

## Overview

This Terraform module provisions separate public AWS Certificate
Manager certificates for the development and production environments
of the Gitea infrastructure.

Certificates are managed independently from application environments
to preserve their lifecycle during infrastructure recreation.

## Architecture

Each environment receives a dedicated ACM certificate.

| Environment | Purpose |
|-------------|---------|
| dev | Development Application Load Balancer |
| prod | Production Application Load Balancer |

Certificates are provisioned in us-east-1.

## Requirements

- Terraform >= 1.10.0 and < 2.0.0
- AWS Provider ~> 6.0
- Terragrunt
- Access to AWS Certificate Manager
- Two distinct public domain names
- Access to the corresponding DNS zone

## Resources

| Resource | Purpose |
|----------|---------|
| aws_acm_certificate.this | Public TLS certificates |

## Inputs

| Name | Type | Required | Description |
|------|------|----------|-------------|
| project_name | string | Yes | Project identifier |
| domains | map(string) | Yes | Development and production domains |

## Input Validation

The module validates:

- Presence of exactly two environment keys: dev and prod.
- Unique domain names.
- Lowercase domain names.
- DNS label length.
- Maximum domain name length.
- Absence of URL schemes and paths.

## Outputs

| Name | Description |
|------|-------------|
| certificate_arns | Certificate ARNs by environment |
| certificate_domains | Requested domain names |
| certificate_statuses | Certificate status at the last Terraform refresh |
| dns_validation_records | DNS validation records required by ACM |

## Deployment

Run from the repository root.

```bash
source .env

export GITEA_DEV_DOMAIN="dev.gitea.example.com"
export GITEA_PROD_DOMAIN="gitea.example.com"

cd terragrunt/bootstrap/acm

terragrunt run -- init
terragrunt run -- validate
terragrunt run -- plan
```

Replace example domains with real domains under your control
before applying the configuration.

```bash
terragrunt run -- apply
```

## DNS Validation

Retrieve the required DNS validation records.

```bash
terragrunt run -- output -json dns_validation_records
```

Publish the returned CNAME records through the authoritative
DNS provider.

DNS records are managed externally to this module.

Keep validation records permanently to support automatic renewal.

The module requests certificates but does not wait for DNS
validation to complete.

Verify that each certificate has reached ISSUED status
before attaching it to an Application Load Balancer.

## Lifecycle

Certificates use create_before_destroy to reduce disruption
during replacement.

The ACM bootstrap unit is independent of dev and prod
application infrastructure.

Destroying an application environment must not destroy
the corresponding ACM certificate.

## Security

- Public ACM certificates.
- DNS-based domain ownership validation.
- Separate certificates for each environment.
- No private keys stored in the repository.
- No DNS provider credentials stored in Terraform code.

## Limitations

Certificate issuance requires valid public domain names
and successful DNS validation.

Example domain names are intended only for configuration
validation and planning.
