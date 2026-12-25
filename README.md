# Gitea on AWS

Gitea 28.4.0 runs behind an HTTPS Application Load Balancer in us-east-1. The Auto Scaling group replaces private instances from a single verified Amazon Linux 2023 image. PostgreSQL, Valkey, EFS and S3 hold the shared state. Git clients use HTTPS. Use Session Manager for host access.

![Gitea deployment and shared state](docs/architecture.svg)

[Editable diagrams.net source](docs/architecture.drawio) · [Architecture decisions](docs/decisions.md) · [Runbook](docs/runbook.md) · [Monthly estimate](docs/costs.md) · [Verification](docs/verification.md)

| Setting | dev | prod |
|---|---|---|
| VPC and outbound routing | 10.100.0.0/16, one NAT | 10.200.0.0/16, NAT per AZ, VPC Flow Logs |
| ASG min / desired / max | 1 / 1 / 2 t3.micro | 2 / 2 / 4 t3.small |
| PostgreSQL | db.t4g.micro, single AZ, 1 day backups | db.t4g.small, Multi-AZ, 7 days |
| Valkey | one cache.t4g.micro | two cache.t4g.small, failover |
| CloudWatch and ALB log retention | 7 days | 30 days |

## First deployment

**Cost warning.** The existing $10 monthly budget only sends notifications. A continuously running environment exceeds it. Review [costs and cleanup](docs/costs.md) before applying. Keep the release switches off while preparing the account.

1. Use a Git checkout. Install the versions in `.tool-versions`, AWS CLI v2, Session Manager plugin, jq, Python 3.12 and pip. Authenticate through a short-lived AWS profile. Copy `.env.example` to `.env`, edit the two real DNS names, notification addresses and profile, then source it. The provider restricts deployments to account `047472448571`. Review the repository and owner IDs in `terragrunt/bootstrap/identity` before using another repository.
2. Run the bootstrap units once from the repository root. Start with `state` only in a fresh account. Preserve its encrypted-at-rest local state separately from Git. If the bucket or OIDC provider already exists, use the existing state or import the resources before applying. Inspect every proposed change.

```bash
source .env
aws sts get-caller-identity
for unit in state budget identity acm; do
  (cd "terragrunt/bootstrap/$unit" && terragrunt run -- apply) || break
done
(cd terragrunt/bootstrap/acm && terragrunt run -- output -json dns_validation_records)
```

3. Send the DNS owner both ACM CNAME records, including name, type and value. Keep them permanently for renewal. Check both ARNs from `terragrunt run -- output -json certificate_arns` with `aws acm describe-certificate --certificate-arn "$ARN" --query Certificate.Status`. Wait for `ISSUED`. ACM lives outside the application lifecycle.
4. Review the [permissions and GitHub prerequisites](docs/release.md). Build the shared image in dev. The builder requires only the dev network and builder unit. The commands below run in Bash with the AWS profile from step 1.

```bash
set -euo pipefail
for unit in network image-builder; do
  (cd "terragrunt/environments/dev/$unit" && terragrunt run -- apply)
done
(cd terragrunt/environments/dev/image-builder && terragrunt run -- output -json packer_inputs) > packer/infrastructure.pkrvars.json
(
  cd packer
  packer init .
  packer build -var-file=variables/default.pkrvars.hcl -var-file=infrastructure.pkrvars.json -var="git_sha=$(git rev-parse HEAD)" .
)
GITEA_AMI_ID=$(jq -er '.builds[-1].artifact_id | split(":")[1]' packer/manifest.json)
export GITEA_AMI_ID
```

5. From the repository root, provision all dev units. The optional private probe is excluded. A private Lambda initializes the application database before compute starts. A failed initialization blocks dependent units. No operator tunnel or database password is required.

```bash
(cd terragrunt/environments/dev && terragrunt run --all -- apply)
(cd terragrunt/environments/dev/alb && terragrunt run -- output -raw alb_dns_name)
```

6. Give the DNS owner a CNAME from the dev application hostname to that ALB DNS name. For an apex domain use the alias target and `alb_zone_id`. Repeat for the prod ALB after approval. Confirm the SNS subscription email. Verify both HTTPS endpoints and the redirect with the [acceptance checks](docs/verification.md). For initial admin setup use a private SSM session on one node and the Gitea admin CLI with a random password and mandatory change. Keep the output out of logs. Public registration is disabled.

## Updates and rollback

Version and SHA256 live together in `packer/variables/default.pkrvars.hcl`. The footer source lives under `gitea/custom`. An AMI tagged `Bootstrap=ansible-v1` is required. Previous shell-based images lack the offline playbook. An infrastructure-only update reuses the verified dev AMI in Parameter Store.

After configuring [GitHub environments and permissions](docs/release.md), merge reviewed changes to main. The release workflow checks dev and promotes the exact same AMI through the protected prod job. For rollback, select **Release Gitea → Run workflow** on main and enter a retained private AMI ID. Check database migration compatibility first. The workflow verifies dev again before prod approval. Automatic ASG rollback covers failed instance refreshes. An external DNS or application check can stop promotion after a completed refresh and requires a separate rollback.

## Repository map

- `ansible/image.yml` assembles, scans, verifies and cleans the AMI. `ansible/runtime/site.yml` configures one node using its instance role.
- `terragrunt/_catalog/modules` holds reusable Terraform. `_catalog/envcommon` wires shared dependencies and environment parameters. Each environment unit owns its state key and provider lock.
- `.github/workflows/infrastructure.yml` coordinates change detection, reusable validation, protected PR plans and sanitized summaries. `release.yml` coordinates verified deployments.
- `tests` exercises the Ansible rendering path and release logic without contacting AWS.
