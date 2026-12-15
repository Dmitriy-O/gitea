# Terraform state bucket

Creates an S3 bucket with versioning, SSE-S3 encryption,
public access blocking and an HTTPS access policy.

## Requirements

Terraform >= 1.10.0 and AWS provider 6.75.0.

## Input

`bucket_name` is the globally unique S3 bucket name.

## Outputs

- `bucket_name`
- `bucket_arn`

## Bootstrap

The Terragrunt unit is located at `terragrunt/bootstrap/state`.

The initial deployment uses a local backend with its state stored
in the unit directory. After creating the bucket, migrate the
bootstrap state to the S3 backend.

An AWS provider configuration must be supplied by the caller.
