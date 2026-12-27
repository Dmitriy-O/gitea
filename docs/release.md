# Release controls

## Account prerequisites

Use the bootstrap operator for IAM setup. The original account already assumes two customer-managed boundaries, `GiteaImageBuilderBoundary` and `GiteaDevRuntimeBoundary`. Review the JSON in `iam/operator` against the target account. The examples include existing EFS, access point, subnet, group and image IDs. Never reuse those IDs for newly created resources. For a fresh installation with no existing boundaries, an authorized operator can set `manage_dev_boundaries = true` in the dev env.hcl before creating the builder and runtime profile. The two modules then create their own boundary resources from the exact policy documents, including dynamic EFS and secret ARNs. Keep this choice stable. For existing external boundaries leave the flag false and coordinate any EFS ARN changes with the account administrator. Keep boundary modification rights outside the ordinary CI roles. A replacement probe image also needs approval in the probe policy.

The default GitHub apply role policies in this repository only cover state and restricted dev network metadata. A complete deployment needs account-approved managed policies. Provide `GITEA_DEPLOYMENT_POLICIES` to the identity bootstrap as JSON mapping `dev` and `prod` to lists of policy ARNs named `gitea-dev-*` and `gitea-prod-*` in this account. Keep this input stable on subsequent identity applies. Review the resulting attachments before applying. The deployer needs the following scoped capabilities.

- Both stages need their own VPC, NAT, SG, ALB, ASG, RDS, cache, EFS, S3, SSM, secret metadata and write-only values, runtime roles, log delivery, Lambda, EventBridge, CloudWatch, SNS and KMS resources. Restrict PassRole to the corresponding workload roles and services. The cache unit needs the environment Valkey secret. The RDS administrator secret belongs to the initialization Lambda.
- Dev builds images in the approved builder subnet and needs the Packer EC2 and SSM operations. Prod accepts the verified image from dev. Each stage writes only its own `/gitea/<stage>/release/ami` after verification.
- Optional cleanup reads both release pointers and launch templates. Scope image deregistration and snapshot deletion to owned Packer artifacts. Keep cleanup off until those grants are reviewed.

## GitHub setup

1. Check that the OIDC subject format matches the immutable repository and owner IDs in the trust policy. The dev role trusts main. Plan and prod trust the exact GitHub environments. Set up **plan** for reviewed, same-repository PRs by the trusted actor. Keep the plan role read-only except for state locking. The plan workflow uses preview values for unavailable dependencies, the certificate, AMI and cache authentication. Review the real deployment inputs separately.
2. Restrict **prod** to main, configure required human reviewers and prevent self-review before setting `ENABLE_PROD_PROMOTION=true`. YAML selects the environment. GitHub enforces reviewer rules. Do not configure `GITEA_APPROVED_PROD` as a repository variable. Only the approved job sets it for the apply.
3. Set repository variables `GITEA_DEV_DOMAIN`, `GITEA_PROD_DOMAIN`, `GITEA_ALERT_EMAIL` and `ENABLE_AWS_PLAN=true`. Require Application checks where applicable and Infrastructure quality gate on protected main. Apply the identity changes before expecting new service plans to succeed.
4. After the first infrastructure and DNS setup, run **Release Gitea** manually on main with the first verified AMI. Set `ENABLE_RELEASES=true` before starting. This publishes the initial dev pointer after verification. The older restricted network deployment stays disabled while full releases are enabled. Leave `ENABLE_PROD_PROMOTION` unset for a dev-only lab.
5. For first prod deployment the DNS owner needs the new ALB name. If DNS is pending, the HTTPS check blocks publication. Set the record and rerun the failed job. Avoid overlapping local applies. GitHub serializes releases including the approval window.

## Retirement and failure handling

With `ENABLE_AMI_CLEANUP=true`, the production job only lists candidates after verification. It does not deregister images. Use an authorized operator in us-east-1 to run `python3 .github/ci/retention.py` first. Review all references outside the two project ASGs, backup policy, sharing and snapshot ownership. Only then use `--confirm ami-...` for a single verified candidate. The operator must independently verify AWS credentials and region. No scheduled deletion is configured.

For a failed release use the ASG activity history, target health and the [runbook](runbook.md). Inspect `aws ssm get-parameter-history --name /gitea/dev/release/ami --query 'Parameters[].[Version,Value]'` for known-good images. Revert the corresponding Git change as well if the next build would repeat the fault.
