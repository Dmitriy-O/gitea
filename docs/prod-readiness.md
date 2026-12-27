# Release review: live DEV, deployed PROD network and proposed services

Run from the root of a trusted checkout using the normal non-root operator in us-east-1.
Do not run against unreviewed PR code with AWS credentials. No approval or apply is implied.
Use Python 3.12, git, curl, the AWS CLI and the repository Terraform/Terragrunt versions.

    python3 -m unittest discover -s tests -p test_prod_readiness.py -v
    python3 ops/release_evidence.py
    python3 ops/prod_preflight.py

## What counts as evidence

| Check | Evidence | Not proven |
|---|---|---|
| Web and Git | Redirect, health, version, metrics block, private main ref via existing Git credentials | Write, restore, or a new rollout |
| Fleet | Exact target membership, EC2 image vs SSM, metadata tokens, private addressing | Availability during instance replacement |
| Data | Live DEV RDS and cache encryption, EFS mounts, S3 public access blocks and versioning | Backup restore or application data integrity |
| Operations | Dashboard, alarm states, notification configuration | Receipt of a real email |
| Network | Live tagged VPC, six subnet mappings, two NATs, ingress and egress | Route reachability or flow log delivery |
| PROD services | Initial local plans: PostgreSQL 3, Valkey 4, storage 12 | Live state, quotes, IAM apply access, or deployed services |

The evidence command creates a private, timestamped Markdown report under the home
directory, never a state dump. CHECK may be a permission or transient error. Do not
publish raw Terraform JSON, credentials, email addresses, or raw debug output.
Git access can use an existing credential helper. Do not embed tokens in URLs.

The service preview copies committed sources from HEAD to a temporary directory.
It removes the S3 backend in that copy, substitutes observed dependencies and uses
the CI cache token placeholder. It permits init to add platform checksums in the
temporary copy, not to upgrade providers. No saved plan is retained or reusable.
Use this before first provisioning only. On changes to module layout or topology
review the checks. The production deployment must plan again against real state.

## Release and shutdown handoff

1. Preserve the current release AMI, Git SHA, scan results, expected main ref and manual
   approval evidence. Do not treat metadata alone as an image scan.
2. Before promotion, verify environment protections, IAM and the budget, backup/restore
   procedure, deployment role and rollback AMI. Promote the same scanned image after
   DEV checks, never rebuild for PROD. Validate DNS, ALB targets across AZs, Git
   access and notification delivery. Document observed results rather than predictions.
3. Before any maintenance stop, stop writes and account for queued jobs. Review
   current resource inventory and backups. Never run a blanket DEV destroy:
   the database skips a final snapshot and Git data lives on EFS.
4. For a foundation-only PROD, follow iam/cd/FOUNDATION.md. Preview security-groups
   removal, review it and request approval separately. Only after successful removal
   review the network plan. Preserve required logs before deletion. Leave bootstrap
   state, certificates, validation CNAMEs and recovery artifacts alone.
5. The private shutdown-dev command is not for a live ASG. Verify residual NATs,
   EIPs, ALBs, running compute, RDS, Valkey, retained disks, EFS and logs separately.
   A report or a successful plan does not stop billing.
