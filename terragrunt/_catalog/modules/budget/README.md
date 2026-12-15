# AWS Monthly Budget

## Overview

This Terraform module creates an account-wide monthly AWS cost budget
with configurable spending thresholds and email notifications.

The module is deployed through Terragrunt as part of the bootstrap
infrastructure and remains independent of application environments.

## Features

- Monthly cost tracking in USD.
- Configurable actual spending thresholds.
- Forecasted spending notifications.
- Email notifications.
- Input validation.
- Shared AWS provider configuration.
- Remote state management through Amazon S3.

## Requirements

| Component | Version |
|-----------|---------|
| Terraform | >= 1.10.0, < 2.0.0 |
| AWS Provider | ~> 6.0 |

## Resources

| Resource | Description |
|----------|-------------|
| aws_budgets_budget.this | Monthly AWS account cost budget |

## Inputs

| Name | Type | Required | Default |
|------|------|----------|---------|
| budget_name | string | Yes | - |
| limit_amount | number | Yes | - |
| notification_email | string | Yes | - |
| thresholds | set(number) | No | [50, 80, 100] |

## Outputs

| Name | Description |
|------|-------------|
| budget_id | AWS Budget identifier |
| budget_name | AWS Budget name |
| monthly_limit_usd | Monthly spending limit in USD |

## Budget Configuration

The project uses a monthly budget of 10 USD.

| Notification | Threshold | Amount |
|--------------|-----------|--------|
| Actual | 50% | 5 USD |
| Actual | 80% | 8 USD |
| Actual | 100% | 10 USD |
| Forecasted | 100% | 10 USD |

## Prerequisites

- Configured AWS credentials.
- Existing Terraform S3 state bucket.
- Appropriate AWS Budgets IAM permissions.
- Valid notification email address.

## Deployment

Run from the repository root.

```bash
export TF_VAR_notification_email="your-email@example.com"

cd terragrunt/bootstrap/budget

terragrunt run -- init
terragrunt run -- validate
terragrunt run -- plan
terragrunt run -- apply
```

## Verification

Run the following commands from the budget deployment directory.

```bash
terragrunt run -- state list
terragrunt run -- output
terragrunt run -- plan
```

A successful deployment should produce a subsequent plan
with no infrastructure changes.

Verify the budget independently through the AWS CLI.

```bash
aws budgets describe-budget \
  --account-id "$(aws sts get-caller-identity --query Account --output text)" \
  --budget-name gitea-monthly-budget
```

## Security

The notification email is supplied through an environment variable
and marked as sensitive.

Terraform state is stored in the project's encrypted and versioned
S3 backend. Access must be restricted because sensitive values can
be present in state.

No static AWS credentials are stored in the module.

## Limitations

Budget notifications do not automatically stop AWS resources.
Billing information and notifications may be delayed.

The budget remains deployed independently of dev and prod
infrastructure lifecycles.

## Cleanup

Only remove the budget when the project is permanently decommissioned.

Run from the budget deployment directory.

```bash
terragrunt run -- destroy
```

Removing the budget disables its associated cost notifications.
