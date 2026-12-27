# Application Load Balancer

Reusable Terraform module for the Gitea application entry point.

## Architecture

- Internet-facing Application Load Balancer.
- Public subnets across multiple availability zones.
- HTTP to HTTPS permanent redirect.
- ACM-managed TLS certificate.
- Private EC2 targets on port 3000.
- Public metrics endpoint restriction.

## Health checks

The target group checks /api/healthz every 30 seconds.

- Expected response: HTTP 200.
- Timeout: 5 seconds.
- Healthy threshold: 2.
- Unhealthy threshold: 3.
- Deregistration delay: 60 seconds.

## Dependencies

- Network
- Security groups
- ACM certificate

## Deployment

Deploy through the corresponding Terragrunt environment.

An issued ACM certificate is required before deployment.

Mock dependency outputs are restricted to validation and planning.

## Security

Production requires deletion protection.

Only the ALB security group should be permitted to reach
the Gitea application port.

TLS terminates at the ALB. Backend communication uses HTTP
within the private application network.

## Integration

The Auto Scaling Group consumes target_group_arn and manages
EC2 target registration automatically.

## Access logs

ALB delivers raw logs to a separate private SSE-S3 bucket with 7-day dev or 30-day prod expiry. An S3 event invokes a Python Lambda which removes query strings and forwards selected fields into the environment access log group. Terraform packages it with the archive provider. Keep access to raw requests restricted.
